local M = {}

M.config = {
  provider = "claude",
  keymap = "<leader>ai",
  max_diff_chars = 20000,
  prompt = [[Write a git commit message for the staged diff below.
Use conventional commits (feat/fix/refactor/chore/docs/test...), imperative mood, max 72 chars.
Default to ONE subject line only, with no body. Most commits should be a single line.
Add a body only if the change is genuinely complex (several unrelated concerns, non-obvious
reasoning, or a breaking change). Then add a blank line and a few short lines on what/why.
Do not use bullet points just to restate the diff.
Never add trailers or attribution: no Co-Authored-By, no "Generated with", no AI mentions.
Do not run any tools or commands, everything you need is in this prompt.
Output ONLY the commit message, no code fences, no quotes, no explanation.]],

  -- `bin` can be a name or an absolute path
  providers = {
    claude = {
      bin = "claude",
      cmd = function(bin, prompt, model)
        local c = { bin, "-p", prompt }
        if model then vim.list_extend(c, { "--model", model }) end
        return c
      end,
      stdin = true,
      model = nil,
    },
    copilot = {
      bin = "copilot",
      cmd = function(bin, prompt, model)
        local c = { bin, "-p", prompt }
        if model then vim.list_extend(c, { "--model", model }) end
        return c
      end,
      stdin = false,
      model = nil,
    },
  },
}

local search_dirs = {
  "~/.local/bin",
  "~/.homebrew/bin",
  "/opt/homebrew/bin",
  "/usr/local/bin",
  "~/.bun/bin",
  "~/.npm-global/bin",
  "~/.claude/local",
}

-- nvm only adds itself to PATH in interactive shells, so npm global bins are often missing in nvim
local function resolve_bin(bin)
  if bin:find("/") then
    local p = vim.fn.expand(bin)
    return vim.fn.executable(p) == 1 and p or nil
  end
  local p = vim.fn.exepath(bin)
  if p ~= "" then return p end

  local nvm = vim.fn.glob("~/.nvm/versions/node/*/bin/" .. bin, false, true)
  table.sort(nvm, function(a, b)
    local function ver(s)
      local x, y, z = s:match("/v(%d+)%.(%d+)%.(%d+)/")
      return { tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0 }
    end
    local va, vb = ver(a), ver(b)
    for i = 1, 3 do
      if va[i] ~= vb[i] then return va[i] > vb[i] end
    end
    return false
  end)
  for _, c in ipairs(nvm) do
    if vim.fn.executable(c) == 1 then return c end
  end

  for _, d in ipairs(search_dirs) do
    local c = vim.fn.expand(d) .. "/" .. bin
    if vim.fn.executable(c) == 1 then return c end
  end
  return nil
end

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "AI Commit" })
end

local function is_junk(l)
  local low = l:lower()
  return l:match("^```")
    or low:match("^%s*co%-authored%-by:")
    or low:match("generated with")
    or low:match("^%s*claude%-session:")
end

local function clean(output)
  local lines = {}
  for _, l in ipairs(vim.split(vim.trim(output), "\n")) do
    if not is_junk(l) then table.insert(lines, l) end
  end
  while #lines > 0 and vim.trim(lines[#lines]) == "" do
    table.remove(lines)
  end
  return lines
end

function M.generate(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local name = M.config.provider
  local p = M.config.providers[name]
  if not p then
    return notify("Unknown provider '" .. name .. "'", vim.log.levels.ERROR)
  end

  local diff = vim.fn.system({ "git", "diff", "--cached", "--no-color" })
  if vim.v.shell_error ~= 0 then
    return notify("git diff failed: " .. diff, vim.log.levels.ERROR)
  end
  if vim.trim(diff) == "" then
    return notify("Nothing staged", vim.log.levels.WARN)
  end
  if #diff > M.config.max_diff_chars then
    diff = diff:sub(1, M.config.max_diff_chars) .. "\n...(diff truncated)"
  end

  local bin_name = p.bin or name
  local bin = resolve_bin(bin_name)
  if not bin then
    return notify(
      ("'%s' not found. Run `which %s` in a terminal and set it in your config:\n"
        .. 'providers = { %s = { bin = "/path/to/%s" } }'):format(bin_name, bin_name, name, bin_name),
      vim.log.levels.ERROR
    )
  end

  local prompt = M.config.prompt
  -- npm scripts use `#!/usr/bin/env node`, so node must be on PATH too
  local opts = { text = true, env = { PATH = vim.fs.dirname(bin) .. ":" .. (vim.env.PATH or "") } }
  if p.stdin then
    opts.stdin = diff
  else
    prompt = prompt .. "\n\n--- DIFF ---\n" .. diff
  end

  notify("Generating with " .. name .. "...")
  local ok, err = pcall(vim.system, p.cmd(bin, prompt, p.model), opts, function(r)
    vim.schedule(function()
      if r.code ~= 0 then
        return notify(name .. " error:\n" .. (r.stderr ~= "" and r.stderr or r.stdout), vim.log.levels.ERROR)
      end
      local lines = clean(r.stdout)
      if #lines == 0 then return notify("Empty output", vim.log.levels.WARN) end
      if vim.api.nvim_buf_is_valid(bufnr) then
        vim.api.nvim_buf_set_lines(bufnr, 0, 0, false, lines)
        notify("Done (" .. name .. ")")
      end
    end)
  end)
  if not ok then notify("Failed to run " .. name .. ": " .. tostring(err), vim.log.levels.ERROR) end
end

function M.setup(opts)
  M.config = vim.tbl_deep_extend("force", M.config, opts or {})

  vim.api.nvim_create_autocmd("FileType", {
    pattern = "gitcommit",
    callback = function(ev)
      vim.keymap.set("n", M.config.keymap, function() M.generate(ev.buf) end,
        { buffer = ev.buf, desc = "AI commit message" })
    end,
  })

  vim.api.nvim_create_user_command("AICommit", function() M.generate() end, {})

  vim.api.nvim_create_user_command("AICommitProvider", function(a)
    if a.args == "" then
      local p = M.config.providers[M.config.provider]
      local bin = p and resolve_bin(p.bin or M.config.provider)
      return notify("Provider: " .. M.config.provider .. "\nBinary: " .. (bin or "NOT FOUND"))
    end
    local name = a.args:lower()
    if not M.config.providers[name] then
      return notify(
        "Unknown provider '" .. a.args .. "'. Available: " .. table.concat(vim.tbl_keys(M.config.providers), ", "),
        vim.log.levels.ERROR
      )
    end
    M.config.provider = name
    notify("Switched provider to " .. name)
  end, {
    nargs = "?",
    complete = function() return vim.tbl_keys(M.config.providers) end,
  })
end

return M
