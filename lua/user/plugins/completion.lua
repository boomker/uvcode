local completion = {}

completion["saghen/blink.cmp"] = {
	lazy = true,
	version = "1.*",
	-- build = 'cargo build --release',
	event = "InsertEnter",
	opts_extend = { "sources.default" },
	config = require("user.configs.completion.blink-cmp"),
	dependencies = {
		{
			"L3MON4D3/LuaSnip",
			version = "v2.*",
			build = "make install_jsregexp",
			config = require("completion.luasnip"),
			dependencies = { "rafamadriz/friendly-snippets" },
		},
		"xzbdmw/colorful-menu.nvim",
		--[[ {
			"Exafunction/codeium.nvim",
			dependencies = {
				"nvim-lua/plenary.nvim",
				"MunifTanjim/nui.nvim",
			},
			config = require("user.configs.completion.codeium"),
		}, ]]
	},
}

return completion
