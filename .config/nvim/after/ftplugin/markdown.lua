local bufnr = vim.api.nvim_get_current_buf()
local parser = vim.treesitter.get_parser(bufnr, "markdown", { error = false })
if not parser then
	return
end

local foldexpr = "v:lua.vim.treesitter.foldexpr()"

local function use_treesitter_folds()
	vim.wo.foldexpr = foldexpr
	vim.wo.foldmethod = "expr"
	vim.wo.foldenable = true
	vim.wo.foldlevel = 99
end

local function close_quotes()
	local query = vim.treesitter.query.get("markdown", "folds")
	if not query then
		return
	end

	local ranges = {}
	for id, node, metadata in query:iter_captures(parser:parse()[1]:root(), bufnr) do
		if query.captures[id] == "fold" and node:type() == "block_quote" then
			local first, _, _, last, last_col = unpack(vim.treesitter.get_range(node, bufnr, metadata[id]))
			last = last_col == 0 and last - 1 or last
			local previous = ranges[#ranges]
			local duplicate = previous and previous.first == first and previous.last == last
			if last - first + 1 > vim.wo.foldminlines and not duplicate then
				ranges[#ranges + 1] = { first = first, last = last }
			end
		end
	end

	-- Close nested quotes while their parents are still open.
	for index = #ranges, 1, -1 do
		vim.cmd("silent! " .. (ranges[index].first + 1) .. "foldclose")
	end
end

-- The fold expression can cache zero levels if the initial parse is still pending.
parser:parse()
use_treesitter_folds()

-- View 1 predates quote defaults. Keep its cursor and save new folding choices in view 2.
local view_slot = 2
if vim.bo.buftype == "" and vim.api.nvim_buf_get_name(bufnr) ~= "" then
	vim.b.miv_view_slot = view_slot
end

local restore_view = vim.api.nvim_create_autocmd("BufWinEnter", {
	buffer = bufnr,
	callback = function()
		if vim.b.miv_view_slot then
			local restored = pcall(vim.cmd, "silent loadview " .. view_slot)
			if restored and vim.wo.foldmethod == "expr" and vim.wo.foldexpr == foldexpr then
				return
			end
			if not restored then
				vim.cmd("silent! loadview 1")
			end
		end
		use_treesitter_folds()
		vim.cmd("normal! zR")
		vim.wo.foldlevel = 99
		close_quotes()
	end,
})

vim.b.undo_ftplugin = (vim.b.undo_ftplugin or 'execute ""')
	.. ('|execute "lua vim.api.nvim_del_autocmd(%d)"'):format(restore_view)
	.. "|unlet! b:miv_view_slot"
	.. "|setlocal foldmethod< foldexpr< foldenable< foldlevel<"
