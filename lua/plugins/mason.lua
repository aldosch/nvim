return {
  "williamboman/mason.nvim",
  -- Deliberately eager. mason.setup() prepends ~/.local/share/nvim/mason/bin
  -- to vim.env.PATH, and the LSP/formatter binaries (lua-language-server,
  -- typescript-language-server, emmet-ls, stylua, prettier, biome) exist ONLY
  -- there, not on the system PATH. Lazy-loading this silently breaks LSP.
  -- Setup is ~7ms, which is not worth the breakage.
  dependencies = {
    "williamboman/mason-lspconfig.nvim",
    "zapling/mason-conform.nvim",
  },
  config = function()
    require("mason").setup({
      ui = {
        icons = {
          package_installed = "✓",
          package_pending = "➜",
          package_uninstalled = "✗"
        }
      }
    })
    require("mason-lspconfig").setup({
      ensure_installed = { "lua_ls", "ts_ls", "emmet_ls" },
      automatic_installation = true,
    })
    require("mason-conform").setup({
      ensure_installed = { "stylua", "prettier", "biome" },
      automatic_installation = true,
    })
  end,
}