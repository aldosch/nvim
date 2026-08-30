return {
  'bngarren/checkmate.nvim',
  -- Markdown checkbox tooling: only relevant in markdown buffers. Lazy
  -- loading on ft also skips its parser require (~7ms) for every other file.
  ft = 'markdown',
  cmd = { 'Checkmate' },
  config = function()
    require('checkmate').setup({})
  end,
}