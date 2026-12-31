local M = {}

function M.setup()
	local ok, mini_snippets = pcall(require, "mini.snippets")
	if not ok then
		return
	end

	local gen_loader = mini_snippets.gen_loader
	local from_lang = gen_loader.from_lang()
	mini_snippets.setup({
		-- Custom snippets live in <config>/snippets/<ft>.lua (hand-maintained);
		-- friendly-snippets JSON is read from runtimepath by the same loader.
		snippets = {
			function(context)
				-- Tree-sitter uses a separate language for inline Markdown.
				if context.lang == "markdown_inline" then
					context = vim.tbl_extend("force", context, { lang = "markdown" })
				end
				return from_lang(context)
			end,
		},
		-- blink.cmp (super-tab) drives expansion and placeholder jumping;
		-- keep only the stop mapping from mini.snippets itself.
		mappings = { expand = "", jump_next = "", jump_prev = "" },
	})
end

return M
