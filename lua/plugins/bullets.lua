return {
  "bullets-vim/bullets.nvim",
  ft = "markdown",
  config = function()
    require("bullets").setup({
      enabled_file_types = { "markdown" },
      set_mappings = false,
      custom_mappings = {
        { "n", "o", "<Plug>(bullets-newline)" },
        -- <CR> runs as nvim-cmp's fallback (cmp claims <CR> on InsertEnter,
        -- copilot on attach). Never insert a bullet while a completion popup
        -- is open: confirm the selected entry, or fall through to a plain
        -- newline when nothing is selected (select = false semantics).
        { "i", "<CR>", function()
          local ok, cmp = pcall(require, "cmp")
          local menu_open = (ok and cmp.visible()) or vim.fn.pumvisible() == 1
          if not menu_open then
            require("bullets.actions").insert_new_bullet()
            return
          end
          if ok and cmp.confirm({ select = false }) then
            return
          end
          local pos = vim.api.nvim_win_get_cursor(0)
          local line = vim.api.nvim_get_current_line()
          local indent = line:match("^%s*") or ""
          vim.api.nvim_buf_set_lines(0, pos[1] - 1, pos[1], false, {
            line:sub(1, pos[2]),
            indent .. line:sub(pos[2] + 1),
          })
          vim.api.nvim_win_set_cursor(0, { pos[1] + 1, #indent })
        end },
      },
    })
  end,
}
