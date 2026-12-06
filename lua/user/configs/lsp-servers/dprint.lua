return {
	cmd = { "dprint", "lsp" },
	filetypes = {
		"yaml",
		"toml",
		"json",
		"jsonc",
		"graphql",
		"markdown",
		"javascript",
		"typescript",
		"javascriptreact",
		"typescriptreact",
	},
	root_markers = { "dprint.json", ".dprint.json", "dprint.jsonc", ".dprint.jsonc", ".git" },
	single_file_support = true,
	settings = {},
}
