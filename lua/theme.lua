-- Theme switcher: detects macOS appearance and loads the right palette.
-- Called at startup (init.lua); also owns a poll timer that re-applies
-- when the effective appearance changes (replaces auto-dark-mode.nvim).
--
-- Detection uses osascript (System Events), not `defaults read -g
-- AppleInterfaceStyle`: with macOS appearance set to Auto, the defaults
-- key stays "Dark" during the light period, so the light theme never
-- loads. osascript reports the effective appearance under Auto.

local M = {}

local UPDATE_INTERVAL_MS = 3000

local timer = nil

local function is_dark()
  local result = vim.fn.system({
    "osascript",
    "-e",
    'tell application "System Events" to tell appearance preferences to get dark mode',
  })
  if vim.v.shell_error == 0 then
    return vim.trim(result) == "true"
  end
  -- Fallback for contexts without System Events (headless, CI): the
  -- defaults key, which is correct whenever Auto is off.
  local fallback = vim.fn.system("defaults read -g AppleInterfaceStyle 2>/dev/null")
  return vim.trim(fallback) == "Dark"
end

function M.apply_dark()
  package.loaded["aldo-dracula"] = nil
  require("aldo-dracula")
end

function M.apply_light()
  package.loaded["aldo-dracula-light"] = nil
  require("aldo-dracula-light")
end

local function apply_if_changed()
  local dark = is_dark()
  if dark == vim.g.aldo_theme_dark then
    return
  end
  vim.g.aldo_theme_dark = dark
  if dark then
    M.apply_dark()
  else
    M.apply_light()
  end
end

function M.apply()
  apply_if_changed()

  if timer then
    return
  end
  local uv = vim.uv or vim.loop
  timer = uv.new_timer()
  timer:start(UPDATE_INTERVAL_MS, UPDATE_INTERVAL_MS, function()
    vim.schedule(apply_if_changed)
  end)
end

return M
