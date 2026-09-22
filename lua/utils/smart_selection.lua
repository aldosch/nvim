local M = {}

local current_node = {} -- bufnr -> treesitter node for the active selection

-- Track node validity across buffer edits
vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
	callback = function()
		current_node[vim.api.nvim_get_current_buf()] = nil
	end,
})
vim.api.nvim_create_autocmd("BufWipeout", {
	callback = function(args)
		current_node[args.buf] = nil
	end,
})

-- Check if treesitter is available for current buffer
local function has_treesitter()
	local ok = pcall(vim.treesitter.get_parser, 0)
	return ok
end

local function same_range(a, b)
	local ar, ac, arr, acc = a:range()
	local br, bc, brr, bcc = b:range()
	return ar == br and ac == bc and arr == brr and acc == bcc
end

-- Climb from anonymous tokens to the nearest named node
local function named(node)
	while node and not node:named() do
		node = node:parent()
	end
	return node
end

local function node_at_cursor()
	local ok, node = pcall(vim.treesitter.get_node, { bufnr = 0 })
	if ok and node then
		return named(node)
	end

	-- No tree yet (e.g. highlighting hasn't started): parse on demand
	local ok_parser, parser = pcall(vim.treesitter.get_parser, 0)
	if not ok_parser or not parser then
		return nil
	end
	pcall(function()
		parser:parse()
	end)
	ok, node = pcall(vim.treesitter.get_node, { bufnr = 0 })
	if not ok then
		return nil
	end
	return named(node)
end

-- Exit visual mode so mark writes and reads aren't clobbered by the live selection
local function exit_visual()
	if vim.fn.mode() ~= "n" then
		vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
	end
end

-- Select a node using visual marks. Node ranges are end-exclusive:
-- a node ending at column ec (0-based) covers up to column ec (1-based inclusive),
-- and a node ending at column 0 of row er covers through the end of row er.
local function select_node(node)
	local sr, sc, er, ec = node:range()
	if sr == er and sc == ec then
		return false
	end

	local end_line, end_col
	if ec == 0 then
		end_line, end_col = er, vim.v.maxcol
	else
		end_line, end_col = er + 1, ec
	end

	exit_visual()
	vim.fn.setpos("'<", { 0, sr + 1, sc + 1, 0 })
	vim.fn.setpos("'>", { 0, end_line, end_col, 0 })
	vim.cmd("normal! gv")
	return true
end

-- Treesitter incremental selection (core API only; the nvim-treesitter
-- incremental_selection module was removed in the main-branch rewrite)
local function ts_expand()
	local bufnr = vim.api.nvim_get_current_buf()
	local mode = vim.api.nvim_get_mode().mode
	local node

	if mode == "n" or current_node[bufnr] == nil then
		node = node_at_cursor()
	else
		-- Climb to the first parent with a larger range than the current node
		local cur = current_node[bufnr]
		node = cur:parent()
		while node and same_range(node, cur) do
			node = node:parent()
		end
	end

	if node == nil then
		-- Already at the root: keep the current selection
		return current_node[bufnr] ~= nil
	end

	if not select_node(node) then
		return false
	end
	current_node[bufnr] = node
	return true
end

local function ts_reduce()
	local bufnr = vim.api.nvim_get_current_buf()
	local node = current_node[bufnr]
	if node == nil then
		return false
	end

	local sr, sc = node:range()

	-- Descend to the child containing the selection start, skipping
	-- wrappers that share the parent's range
	local child = node
	while true do
		local next_child
		for i = 0, child:named_child_count() - 1 do
			local c = child:named_child(i)
			local cr, cc, cer, cec = c:range()
			local contains_start = (cr < sr or (cr == sr and cc <= sc))
				and (cer > sr or (cer == sr and cec > sc))
			if contains_start then
				next_child = c
				break
			end
		end
		if next_child == nil or not same_range(next_child, child) then
			child = next_child
			break
		end
		child = next_child
	end

	if child == nil then
		-- No child contains the selection start (e.g. at the root): fall back to the first child
		local first = node:named_child(0)
		if first and not same_range(first, node) then
			child = first
		end
	end

	if child == nil or same_range(child, node) then
		return true
	end
	if not select_node(child) then
		return true
	end
	current_node[bufnr] = child
	return true
end

-- Fallback expand selection for non-treesitter files
local function fallback_expand()
	local mode = vim.api.nvim_get_mode().mode
	exit_visual()

	if mode == "n" then
		-- Start with current word
		vim.cmd("normal! viw")
		return
	end

	local start_pos = vim.fn.getpos("'<")
	local end_pos = vim.fn.getpos("'>")
	local start_line, start_col = start_pos[2], start_pos[3]
	local end_line, end_col = end_pos[2], end_pos[3]

	-- Get current line content
	local lines = vim.api.nvim_buf_get_lines(0, start_line - 1, end_line, false)

	if #lines == 1 then
		-- Single line selection - expand to word boundaries, then line
		local line = lines[1]

		-- Try to expand to word boundaries
		local word_start = start_col
		local word_end = end_col

		while word_start > 1 and line:sub(word_start - 1, word_start - 1):match("[%w_]") do
			word_start = word_start - 1
		end

		while word_end < #line and line:sub(word_end + 1, word_end + 1):match("[%w_]") do
			word_end = word_end + 1
		end

		if word_start ~= start_col or word_end ~= end_col then
			vim.fn.setpos("'<", { 0, start_line, word_start, 0 })
			vim.fn.setpos("'>", { 0, end_line, word_end, 0 })
			vim.cmd("normal! gv")
			return
		end

		-- Expand to whole line
		vim.cmd("normal! V")
	else
		-- Multi-line selection - expand by one line each direction
		local total_lines = vim.api.nvim_buf_line_count(0)
		if start_line > 1 or end_line < total_lines then
			local new_start = math.max(1, start_line - 1)
			local new_end = math.min(total_lines, end_line + 1)
			vim.fn.setpos("'<", { 0, new_start, 1, 0 })
			vim.fn.setpos("'>", { 0, new_end, vim.v.maxcol, 0 })
			vim.cmd("normal! gv")
		end
	end
end

-- Fallback reduce selection for non-treesitter files
local function fallback_reduce()
	local mode = vim.api.nvim_get_mode().mode
	exit_visual()
	if mode ~= "v" and mode ~= "V" then
		return
	end

	local start_pos = vim.fn.getpos("'<")
	local end_pos = vim.fn.getpos("'>")
	local start_line, start_col = start_pos[2], start_pos[3]
	local end_line, end_col = end_pos[2], end_pos[3]

	if mode == "V" then
		if start_line == end_line then
			-- Line visual mode on one line - select the line's content charwise
			vim.cmd("normal! ^vg_")
		elseif start_line < end_line - 1 then
			-- Multiple lines, reduce by one line
			vim.fn.setpos("'<", { 0, start_line + 1, 1, 0 })
			vim.fn.setpos("'>", { 0, end_line - 1, 1, 0 })
			vim.cmd("normal! gv")
		end
		return
	end

	if start_line == end_line then
		-- Character visual mode - reduce by characters
		local new_start = start_col + 1
		local new_end = end_col - 1
		if new_start < new_end then
			vim.fn.setpos("'<", { 0, start_line, new_start, 0 })
			vim.fn.setpos("'>", { 0, end_line, new_end, 0 })
			vim.cmd("normal! gv")
		end
	elseif start_line < end_line - 1 then
		-- Multi-line - reduce by one line
		vim.fn.setpos("'<", { 0, start_line + 1, 1, 0 })
		vim.fn.setpos("'>", { 0, end_line - 1, vim.v.maxcol, 0 })
		vim.cmd("normal! gv")
	end
end

-- Smart expand that uses treesitter when available, fallback otherwise
function M.smart_expand()
	if has_treesitter() and ts_expand() then
		return
	end
	fallback_expand()
end

-- Smart reduce that uses treesitter when available, fallback otherwise
function M.smart_reduce()
	if has_treesitter() and ts_reduce() then
		return
	end
	fallback_reduce()
end

return M
