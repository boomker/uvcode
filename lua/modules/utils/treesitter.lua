local M = {}

function M.can_build_parsers()
	if vim.fn.executable("tree-sitter") ~= 1 then
		return false
	end
	if vim.fn.has("win32") == 1 then
		return vim.fn.executable("cl") == 1
	end
	for _, compiler in ipairs({ "cc", "gcc", "clang" }) do
		if vim.fn.executable(compiler) == 1 then
			return true
		end
	end
	return false
end

function M.notify_unbuildable(languages)
	vim.notify(
		"Treesitter parsers are missing: "
			.. table.concat(languages, ", ")
			.. ". Install tree-sitter CLI and a C compiler, then run :TSInstall.",
		vim.log.levels.WARN,
		{ title = "Treesitter" }
	)
end

return M
