return vim.schedule_wrap(function()
	vim.api.nvim_set_option_value("indentexpr", "v:lua.require'nvim-treesitter'.indentexpr()", {})

	require("modules.utils").load_plugin("nvim-treesitter", {})

	vim.treesitter.language.register("json", "jsonc")

	local installed = require("nvim-treesitter.config").get_installed()
	local missing = vim.tbl_filter(function(lang)
		return not vim.list_contains(installed, lang)
	end, require("core.settings").treesitter_deps)
	if #missing == 0 then
		return
	end
	local build = require("modules.utils.treesitter")
	if build.can_build_parsers() then
		require("nvim-treesitter").install(missing)
	else
		build.notify_unbuildable(missing)
	end
end)
