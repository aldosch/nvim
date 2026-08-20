return {
  "mg979/vim-visual-multi",
  event = "VeryLazy",
  init = function()
    -- g:VM_maps must be set before the plugin loads, so use `init`.
    -- Map names come from autoload/vm/maps/all.vim in the plugin.
    vim.g.VM_maps = {
      -- Main entry: select word under cursor; press again to add the next match.
      -- Works from normal mode (word-boundary) and visual mode (no boundary).
      ["Find Under"] = "<C-n>",
      ["Find Subword Under"] = "<C-n>",

      -- Vertical column of cursors (no search). Default keys, Control passes
      -- through Ghostty. [count] adds more cursors at once.
      ["Add Cursor Down"] = "<C-Down>",
      ["Add Cursor Up"] = "<C-Up>",

      -- Select ALL matches of the word under cursor (normal mode) or of the
      -- visual selection (visual mode). VSCode cmd+shift+L equivalent.
      -- Ghostty intercepts cmd+a, so use a leader key instead.
      ["Select All"] = "<leader>vma",
      ["Visual All"] = "<leader>vma",

      -- From a line-wise visual selection (V): place a cursor at the start of
      -- every selected line. Then press A to append to the end of all lines,
      -- or I to insert at the start. Solves the "add chars to end of selection"
      -- case without visual block mode.
      ["Visual Cursors"] = "<leader>vmc",

      -- From a visual selection: turn each line's selection into a VM region
      -- (extend mode). Press A to append after each region.
      ["Visual Add"] = "<leader>vme",

      -- From a visual selection: find the next match of the selected text.
      ["Visual Find"] = "<leader>vmf",

      -- From a visual selection: enter a regex to match within it.
      ["Visual Regex"] = "<leader>vmr",
    }

    -- Quiet statusline / no mapping dump on startup.
    vim.g.VM_show_mappings = 0
    vim.g.VM_silent_exit = 1
    -- Subtle match highlighting (plays nice with the dracula theme).
    vim.g.VM_highlight_matches = "underline"
    -- Keep VM's own defaults for everything we didn't list above (n/N/q/Q,
    -- i/a/I/A, s, m, <Tab> to toggle cursor/extend mode, etc.).
    vim.g.VM_default_mappings = 1
  end,
}
