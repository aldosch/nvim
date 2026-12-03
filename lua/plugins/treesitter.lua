return {
  "nvim-treesitter/nvim-treesitter",
  branch = "main",
  lazy = false,
  build = ":TSUpdate",
  config = function()
    require("nvim-treesitter").setup()

    -- Self-heal dangling query symlinks in the install dir.
    -- nvim-treesitter symlinks site/queries/<lang> to absolute paths inside
    -- the plugin dir. When ~/.local/share/nvim is carried to a machine with
    -- a different home, those absolute targets stop resolving and every
    -- affected language silently loses treesitter highlighting
    -- (vim.treesitter.start() fails; buffers fall back to legacy syntax).
    -- Upstream never re-links them: needs_update() short-circuits on the
    -- parser revision, which still matches.
    local function repair_query_symlinks()
      local queries_dir = vim.fs.joinpath(vim.fn.stdpath("data"), "site", "queries")
      local src_root = vim.fn.fnamemodify(
        vim.api.nvim_get_runtime_file("lua/nvim-treesitter/config.lua", false)[1] or "",
        ":h:h:h"
      )
      if src_root == "" or not vim.uv.fs_stat(queries_dir) then
        return
      end
      for name in vim.fs.dir(queries_dir) do
        local link = vim.fs.joinpath(queries_dir, name)
        local src = vim.fs.joinpath(src_root, "runtime", "queries", name)
        -- fs_stat follows the link: nil means it dangles.
        if not vim.uv.fs_stat(link) and vim.uv.fs_stat(src) then
          vim.uv.fs_unlink(link)
          vim.uv.fs_symlink(src, link, { dir = true })
          vim.notify(
            ("nvim-treesitter: repaired dangling query symlink for %s"):format(name),
            vim.log.levels.WARN
          )
        end
      end
    end

    repair_query_symlinks()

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
