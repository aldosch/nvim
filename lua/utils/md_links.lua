-- OSC 8 hyperlinks for markdown buffers.
-- render-markdown.nvim conceals link destinations, so Ghostty's plain
-- URL detection can't see them anymore. Neovim 0.10+ extmarks accept a
-- `url` field that the TUI emits as an OSC 8 hyperlink, so we mirror
-- every markdown_inline link node into a url extmark covering its range:
-- cmd+click opens the destination even while it is concealed.

local M = {}

local ns = vim.api.nvim_create_namespace("md_osc8_links")

local attached = {} -- bufnr -> true
local pending = nil -- bufnr queued for a debounced refresh
local timer = vim.uv.new_timer()

local query

local function get_query()
	if not query then
		query = vim.treesitter.query.parse(
			"markdown_inline",
			[[
				(inline_link) @link
				(image) @link
				(uri_autolink) @link
				(email_autolink) @link
			]]
		)
	end
	return query
end

-- Resolve the URL a link node points at, or nil for non-link nodes.
local function destination(node, buf)
	local kind = node:type()
	if kind == "email_autolink" then
		local text = vim.treesitter.get_node_text(node, buf)
		return "mailto:" .. text:gsub("[<>]", "")
	end
	if kind == "uri_autolink" then
		local text = vim.treesitter.get_node_text(node, buf)
		return text:gsub("[<>]", "")
	end
	for child in node:iter_children() do
		if child:named() and child:type() == "link_destination" then
			local text = vim.treesitter.get_node_text(child, buf)
			local url = text:gsub("[<>]", "")
			-- Same-document anchors are not openable URLs.
			if url == "" or url:sub(1, 1) == "#" then
				return nil
			end
			return url
		end
	end
	return nil
end

local function emit(node, buf)
	local url = destination(node, buf)
	-- Skip same-document anchors; they are not openable URLs.
	if not url or url == "" or url:sub(1, 1) == "#" then
		return
	end
	local start_row, start_col, end_row, end_col = node:range()
	vim.api.nvim_buf_set_extmark(buf, ns, start_row, start_col, {
		end_row = end_row,
		end_col = end_col,
		url = url,
	})
end

function M.refresh(buf)
	buf = buf or vim.api.nvim_get_current_buf()
	if not vim.api.nvim_buf_is_valid(buf) or not attached[buf] then
		return
	end
	vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
	local ok, parser = pcall(vim.treesitter.get_parser, buf)
	if not ok then
		return
	end
	-- nvim 0.12: parse(true) is required to parse injected languages
	-- (markdown_inline); a bare parse() only parses the root tree.
	parser:parse(true)
	local ok_q, q = pcall(get_query)
	if not ok_q then
		return
	end
	parser:for_each_tree(function(tree, ltree)
		if ltree:lang() == "markdown_inline" then
			for _, node in q:iter_captures(tree:root(), buf) do
				emit(node, buf)
			end
		end
	end)
end

local function schedule_refresh(buf)
	pending = buf
	timer:stop()
	timer:start(150, 0, vim.schedule_wrap(function()
		if pending then
			M.refresh(pending)
			pending = nil
		end
	end))
end

function M.attach(buf)
	buf = buf or vim.api.nvim_get_current_buf()
	if attached[buf] then
		return
	end
	attached[buf] = true
	local group = vim.api.nvim_create_augroup("md_osc8_links", { clear = false })
	vim.api.nvim_create_autocmd({ "BufWinEnter", "TextChanged", "TextChangedI", "InsertLeave" }, {
		group = group,
		buffer = buf,
		callback = function(args)
			schedule_refresh(args.buf)
		end,
	})
	schedule_refresh(buf)
end

vim.api.nvim_create_autocmd("BufUnload", {
	group = vim.api.nvim_create_augroup("md_osc8_links_cleanup", { clear = true }),
	callback = function(args)
		attached[args.buf] = nil
	end,
})

-- URL of the link under the cursor, or nil.
function M.cursor_url()
	local buf = vim.api.nvim_get_current_buf()
	local row, col = unpack(vim.api.nvim_win_get_cursor(0))
	local pos = { row - 1, col }
	local ok, parser = pcall(vim.treesitter.get_parser, buf)
	if not ok then
		return nil
	end
	parser:parse(true)
	local ok_q, q = pcall(get_query)
	if not ok_q then
		return nil
	end
	local found
	parser:for_each_tree(function(tree, ltree)
		if ltree:lang() == "markdown_inline" and not found then
			for _, node in q:iter_captures(tree:root(), buf) do
				local r0, c0, r1, c1 = node:range()
				local inside = (pos[1] > r0 or (pos[1] == r0 and pos[2] >= c0))
					and (pos[1] < r1 or (pos[1] == r1 and pos[2] < c1))
				if inside then
					found = destination(node, buf)
					return
				end
			end
		end
	end)
	return found
end

-- gx for markdown: open the link destination under the cursor, which
-- core gx cannot reach when the destination is concealed. Falls back
-- to the cfile behavior of core gx otherwise.
function M.open_under_cursor()
	local url = M.cursor_url()
	if url then
		vim.ui.open(url)
		return
	end
	pcall(vim.ui.open, vim.fn.expand("<cfile>"))
end

return M
