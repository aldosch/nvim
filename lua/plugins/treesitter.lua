return {
  "nvim-treesitter/nvim-treesitter",
  branch = "main",
  lazy = false,
  build = ":TSUpdate",
  config = function()
    require("nvim-treesitter").setup()

    local parsers = {
      "lua", "vim", "vimdoc", "query",
      "javascript", "typescript", "tsx", "json",
      "html", "css", "markdown", "markdown_inline", "bash",
      "python", "rust", "go", "yaml", "nix",
    }

    local install = require("nvim-treesitter").install(parsers)
    if #vim.api.nvim_list_uis() == 0 then
      install:wait(300000)
    end

    vim.api.nvim_create_autocmd("FileType", {
      pattern = "*",
      callback = function()
        if pcall(vim.treesitter.start) then
          vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
      end,
      desc = "Start treesitter highlighting and indentation",
    })

    local function select_range(sr, sc, er, ec)
      vim.api.nvim_win_set_cursor(0, { sr + 1, sc })
      vim.cmd("normal! v")
      vim.api.nvim_win_set_cursor(0, { er + 1, math.max(0, ec - 1) })
    end

    vim.keymap.set("n", "<C-space>", function()
      local node = vim.treesitter.get_node()
      if not node then return end
      select_range(node:range())
    end, { desc = "Init treesitter selection" })

    vim.keymap.set("v", "<C-space>", function()
      local node = vim.treesitter.get_node()
      if not node then return end
      local parent = node:parent()
      if parent then
        select_range(parent:range())
      end
    end, { desc = "Expand selection to parent node" })

    vim.keymap.set("v", "<C-backspace>", function()
      local node = vim.treesitter.get_node()
      if not node then return end
      for child in node:iter_children() do
        if child and child:named() then
          select_range(child:range())
          return
        end
      end
    end, { desc = "Shrink selection to child node" })
  end,
}
