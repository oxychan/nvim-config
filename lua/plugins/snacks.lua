-- Show dotfiles (.env, .github, .nuxt, ...) by default.
-- Toggle at runtime: explorer `H` (hidden) / `I` (gitignored); pickers <A-h> / <A-i>.
return {
  "folke/snacks.nvim",
  opts = {
    picker = {
      sources = {
        -- ignored = true so gitignored files like .env show in the tree (dimmed)
        explorer = { hidden = true, ignored = true, exclude = { ".git", ".DS_Store" } },
        -- pickers skip gitignored (node_modules, vendor) to stay fast; <A-i> to include
        files = { hidden = true },
        grep = { hidden = true },
      },
    },
  },
}
