local lang = {}

lang["barrett-ruth/live-server.nvim"] = {
	lazy = true,
	config = true,
	ft = { "html", "markdown" },
	build = "pnpm add -g live-server",
	cmd = { "LiveServerStart", "LiveServerStop" },
}

lang["bezhermoso/tree-sitter-ghostty"] = {
	build = "make nvim_install",
	ft = "ghostty",
}

lang["linux-cultist/venv-selector.nvim"] = {
	event = "VeryLazy",
	opts = {
		options = {
			enable_default_searches = false,
			on_venv_activate_callback = function()
				require("user.python_env").remember()
			end,
		},
		search = {
			cwd_venvs = {
				command = "fd '/bin/python$' '$CWD' --full-path --hidden --no-ignore --color never",
			},
			ws_venvs = {
				command = "fd '/bin/python$' '$WORKSPACE_PATH' --full-path --hidden --no-ignore --color never",
			},
		},
	},
	ft = "python",
	keys = {
		{ "<leader>se", "<cmd>VenvSelect<cr>", desc = "Select venv" },
	},
	config = function(_, opts)
		require("venv-selector").setup(opts)
		require("user.python_env").setup()
	end,
	dependencies = { "neovim/nvim-lspconfig", "nvim-telescope/telescope.nvim", "mfussenegger/nvim-dap-python" },
}

-- === overwrite plugins config -- ===

lang["MeanderingProgrammer/render-markdown.nvim"] = {
	lazy = true,
	ft = { "markdown", "Avante" },
	config = require("lang.render-markdown"),
	dependencies = {
		"nvim-tree/nvim-web-devicons",
		"nvim-treesitter/nvim-treesitter",
	},
}

return lang
