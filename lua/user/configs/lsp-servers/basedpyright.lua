local root_files = {
	"Pipfile",
	"setup.py",
	"setup.cfg",
	"pyproject.toml",
	"requirements.txt",
	"pyrightconfig.json",
	".git",
}

local function organize_imports()
	local params = {
		command = "basedpyright.organizeimports",
		arguments = { vim.uri_from_bufnr(0) },
	}

	local clients = vim.lsp.get_clients({
		bufnr = vim.api.nvim_get_current_buf(),
		name = "basedpyright",
	})
	for _, client in ipairs(clients) do
		client:request("workspace/executeCommand", params, nil, vim.api.nvim_get_current_buf())
	end
end

return {
	cmd = { "basedpyright-langserver", "--stdio" },
	filetypes = { "python" },
	root_markers = root_files,
	before_init = require("user.python_env").before_init,
	single_file_support = true,
	settings = {
		basedpyright = {
			analysis = {
				autoSearchPaths = true,
				autoImportCompletions = true,
				reportMissingTypeStubs = false,
				typeCheckingMode = "basic", -- standard
				diagnosticMode = "openFilesOnly",
				diagnosticSeverityOverrides = {
					reportUnusedImport = "information",
					reportUnusedFunction = "information",
					reportUnusedVariable = "information",
					reportGeneralTypeIssues = "none",
					reportOptionalSubscript = "none",
					reportPrivateImportUsage = "none",
					reportOptionalMemberAccess = "none",
				},
			},
		},
	},
	on_attach = function(_, bufnr)
		vim.api.nvim_buf_create_user_command(bufnr, "PyrightOrganizeImports", organize_imports, {
			desc = "Organize Imports",
		})
	end,
}
