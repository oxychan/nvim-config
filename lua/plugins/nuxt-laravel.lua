-- Extras (lang.php, lang.vue, lang.typescript, lang.tailwind, formatting.prettier,
-- linting.eslint, test.core) live in lazyvim.json. This file only adds what they miss.
return {
  -- Blade: filetype is detected natively, just need the parsers
  {
    "nvim-treesitter/nvim-treesitter",
    opts = { ensure_installed = { "blade", "php_only" } },
  },

  {
    "mason-org/mason.nvim",
    -- pint not here: Laravel projects ship vendor/bin/pint, conform picks it up
    opts = { ensure_installed = { "blade-formatter" } },
  },

  -- Laravel style: pint (uses project's vendor/bin/pint when present)
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        php = { "pint" },
        blade = { "blade-formatter" },
      },
    },
  },

  -- phpcs falls back to PEAR standard and floods Laravel code with warnings;
  -- only run it when the project ships its own ruleset
  {
    "mfussenegger/nvim-lint",
    opts = {
      linters = {
        phpcs = {
          condition = function(ctx)
            return vim.fs.find({ "phpcs.xml", "phpcs.xml.dist", ".phpcs.xml", ".phpcs.xml.dist" }, {
              path = ctx.filename,
              upward = true,
            })[1] ~= nil
          end,
        },
      },
    },
  },

  -- Nuxt tests (Pest/PHPUnit adapters already come from lang.php)
  {
    "nvim-neotest/neotest",
    optional = true,
    dependencies = { "marilari88/neotest-vitest" },
    -- keyed, not list: a list entry would overwrite lang.php's "neotest-pest" at index 1
    opts = { adapters = { ["neotest-vitest"] = {} } },
  },
}
