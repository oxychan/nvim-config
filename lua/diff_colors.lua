-- Diff colors for diffview (and any :diff): green add, red delete, yellow modified.
-- Works with any colorscheme: re-applied on every ColorScheme event, overriding the theme's diff groups.
-- Kept dark on purpose: only bg is set, so treesitter fg colors must stay readable on top.
-- <leader>uv: edit the 3 colors live; saved to stdpath("data")/diff-colors.json.
local file = vim.fn.stdpath("data") .. "/diff-colors.json"
local defaults = { add = "#233a30", delete = "#3a2230", change = "#2f2d1f" }

local function load()
  local ok, saved = pcall(function() return vim.json.decode(table.concat(vim.fn.readfile(file), "\n")) end)
  return vim.tbl_extend("force", defaults, ok and type(saved) == "table" and saved or {})
end

-- DiffText (exact changed chars) = change color brightened, so it follows whatever you pick
local function brighten(hex, f)
  return string.format("#%02x%02x%02x", unpack(vim.tbl_map(function(i)
    return math.min(255, math.floor(tonumber(hex:sub(i, i + 1), 16) * f))
  end, { 2, 4, 6 })))
end

local function groups(c)
  return {
    DiffAdd = { bg = c.add },
    DiffDelete = { bg = c.delete, fg = brighten(c.delete, 1.6) }, -- fg = the ╱╱╱ filler lines
    DiffChange = { bg = c.change },
    DiffText = { bg = brighten(c.change, 1.7), bold = true },
  }
end

local function apply(c)
  for name, hl in pairs(groups(c or load())) do vim.api.nvim_set_hl(0, name, hl) end
end

local function edit()
  local c = load()
  local fields = { { "add", "Added" }, { "delete", "Removed" }, { "change", "Modified" } }
  local function ask(i)
    if i > #fields then
      vim.fn.writefile({ vim.json.encode(c) }, file)
      apply(c)
      return
    end
    local key, label = fields[i][1], fields[i][2]
    vim.ui.input({ prompt = label .. " bg (#rrggbb, empty = keep, 'reset' = default): ", default = c[key] }, function(v)
      if v == nil then return end -- <Esc> cancels everything
      if v == "reset" then
        c[key] = defaults[key]
      elseif v:match("^#%x%x%x%x%x%x$") then
        c[key] = v
      elseif v ~= "" then
        vim.notify("Not a #rrggbb color, kept " .. c[key], vim.log.levels.WARN)
      end
      ask(i + 1)
    end)
  end
  ask(1)
end

apply() -- colorscheme is already loaded by the time init.lua requires this
vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("diff_colors", { clear = true }),
  callback = function() apply() end,
})
vim.keymap.set("n", "<leader>uv", edit, { desc = "Diff Colors" })
