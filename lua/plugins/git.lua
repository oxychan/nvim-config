-- GitLens-style inline blame on the cursor line.
-- Full commit popup: <leader>ghb. Whole-file blame: <leader>ghB. Toggle inline: <leader>uB.
return {
  {
    "lewis6991/gitsigns.nvim",
    opts = {
      current_line_blame = true,
      current_line_blame_opts = { delay = 300 },
      current_line_blame_formatter = "<author>, <author_time:%R> • <summary>",
    },
    keys = {
      { "<leader>uB", function() require("gitsigns").toggle_current_line_blame() end, desc = "Toggle Line Blame" },
    },
  },
  -- Replaces lazygit: these keys take over LazyVim's default <leader>gg / <leader>gG.
  {
    "sindrets/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory" },
    opts = {
      keymaps = {
        file_panel = {
          { "n", "cc", "<Cmd>Git commit <bar> wincmd J<CR>", { desc = "Commit staged" } },
          { "n", "ca", "<Cmd>Git commit --amend <bar> wincmd J<CR>", { desc = "Amend last commit" } },
        },
      },
    },
    keys = {
      {
        "<leader>gg",
        function()
          vim.cmd(next(require("diffview.lib").views) and "DiffviewClose" or "DiffviewOpen")
        end,
        desc = "Diffview Toggle",
      },
      { "<leader>gG", "<cmd>DiffviewFileHistory %<cr>", desc = "Diffview File History" },
    },
  },
  {
    "tpope/vim-fugitive",
    cmd = { "Git", "G" },
  },
}
