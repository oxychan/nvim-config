-- bootstrap lazy.nvim, LazyVim and your plugins
require("config.lazy")
require("diff_colors")

require("ai_commit").setup({
  provider = "claude", -- "claude" | "copilot"
})
