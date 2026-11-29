-- Louder diff colors for diffview (and any :diff): green add, red delete, yellow modified.
return {
  "folke/tokyonight.nvim",
  opts = {
    on_highlights = function(hl)
      hl.DiffAdd = { bg = "#2f5d3a" }
      hl.DiffDelete = { bg = "#6e2f3b" }
      hl.DiffChange = { bg = "#5a4d1a" } -- whole modified line
      hl.DiffText = { bg = "#8a7318", bold = true } -- exact changed chars inside it
    end,
  },
}
