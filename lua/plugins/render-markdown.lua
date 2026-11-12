-- Renders markdown in normal mode: link destinations concealed to an
-- icon + text, checkboxes, tables, code blocks. Raw markdown shows on
-- the cursor line (anti-conceal) and in insert mode. Only relevant in
-- markdown buffers, so it lazy-loads on ft.
return {
  "MeanderingProgrammer/render-markdown.nvim",
  dependencies = { "nvim-treesitter/nvim-treesitter" },
  ft = { "markdown" },
  opts = {
    heading = {
      -- Keep the sign column for git signs only.
      sign = false,
    },
  },
  config = function(_, opts)
    require("render-markdown").setup(opts)

    -- OSC 8 url extmarks keep links cmd+click-able in Ghostty while
    -- their destinations are concealed.
    vim.api.nvim_create_autocmd("FileType", {
      pattern = "markdown",
      group = vim.api.nvim_create_augroup("md_render", { clear = false }),
      callback = function(args)
        require("utils.md_links").attach(args.buf)
        vim.keymap.set("n", "gx", function()
          require("utils.md_links").open_under_cursor()
        end, { buffer = args.buf, desc = "Open markdown link under cursor" })
      end,
    })

    vim.keymap.set("n", "<leader>mt", "<cmd>RenderMarkdown toggle<CR>", { desc = "Toggle markdown rendering" })
  end,
}
