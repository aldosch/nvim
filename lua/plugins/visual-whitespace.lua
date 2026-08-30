return {
  "mcauley-penney/visual-whitespace.nvim",
  -- Only renders in Visual mode; can't be needed during startup.
  event = "VeryLazy",
  config = function()
    require("visual-whitespace").setup({
      highlight = { link = "Visual" },
      space_char = "·",
      tab_char = "→",
      nl_char = "↲",
      cr_char = "←",
    })
  end,
}