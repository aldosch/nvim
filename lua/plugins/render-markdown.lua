-- Links-only markdown rendering: link destinations conceal to an
-- icon + text, revealed on the cursor line (anti-conceal) and in
-- insert mode. Every other section is disabled so the rest of the
-- buffer stays raw markdown. Only relevant in markdown buffers, so
-- it lazy-loads on ft.
return {
  "MeanderingProgrammer/render-markdown.nvim",
  dependencies = { "nvim-treesitter/nvim-treesitter" },
  ft = { "markdown" },
  opts = {
    bullet = { enabled = false },
    checkbox = { enabled = false },
    code = { enabled = false },
    dash = { enabled = false },
    heading = { enabled = false },
    html = { enabled = false },
    inline_highlight = { enabled = false },
    latex = { enabled = false },
    paragraph = { enabled = false },
    pipe_table = { enabled = false },
    quote = { enabled = false },
    sign = { enabled = false },
    yaml = { enabled = false },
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
