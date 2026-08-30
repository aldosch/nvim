-- Byte-compilation cache for Lua modules. Cuts repeated module lookup/compile
-- cost on every startup. Requires nvim 0.9+.
vim.loader.enable()

vim.g.mapleader = " "
vim.g.maplocalleader = " "

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
	vim.fn.system({
		"git",
		"clone",
		"--filter=blob:none",
		"https://github.com/folke/lazy.nvim.git",
		"--branch=stable",
		lazypath,
	})
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup("plugins", {
	performance = {
		cache = { enabled = true },
		reset_packpath = true,
		rtp = {
			reset = true,
			-- Built-in plugins we never use. Each one skipped is runtime path
			-- scanning and sourcing we don't pay for at startup.
			-- Deliberately NOT disabled: matchit and matchparen (bracket/tag
			-- matching, genuinely useful for web dev, only a few ms each).
			disabled_plugins = {
				"gzip",
				"netrwPlugin", -- oil.nvim is the file explorer
				"tarPlugin",
				"tohtml",
				"tutor",
				"zipPlugin",
			},
		},
	},
})

require("config.settings")
require("config.keymaps")
require("config.autocmds")

require("theme").apply()
