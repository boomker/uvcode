-- https://github.com/hrsh7th/vscode-langservers-extracted
return {
	cmd = { "vscode-html-language-server", "--stdio" },
	filetypes = { "html" },
	init_options = {
		configurationSection = { "html", "css", "javascript" },
		embeddedLanguages = { css = true, javascript = true },
	},
	flags = { debounce_text_changes = 500 },
	single_file_support = true,
	settings = {},
}
