return {
  "stevearc/conform.nvim",
  event = { "BufWritePre" },
  config = function()
    local util = require("conform.util")

    local web = { "oxfmt", "biome", "deno_fmt", "prettier" }

    require("conform").setup({
      formatters_by_ft = {
        lua = { "stylua" },
        javascript = web,
        typescript = web,
        javascriptreact = web,
        typescriptreact = web,
        json = web,
        jsonc = web,
        html = web,
        css = web,
        markdown = web,
      },
      default_format_opts = {
        lsp_format = "fallback",
        stop_after_first = true,
      },
      format_on_save = {
        timeout_ms = 500,
      },
      formatters = {
        oxfmt = {
          require_cwd = true,
          condition = function(_, ctx)
            return vim.fs.root(ctx.dirname, { ".oxfmtrc.json", ".oxfmtrc.jsonc", "oxfmt.config.ts" }) ~= nil
          end,
        },
        biome = {
          require_cwd = true,
        },
        deno_fmt = {
          cwd = util.root_file({ "deno.json", "deno.jsonc" }),
          require_cwd = true,
        },
        prettier = {
          require_cwd = true,
        },
      },
    })
  end,
}
