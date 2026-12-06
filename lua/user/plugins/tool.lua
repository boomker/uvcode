local tool = {}
local settings = require("core.settings")

tool["folke/snacks.nvim"] = {
	lazy = false,
	priority = 1000,
	opts = {
		input = { enabled = true, win = { wo = { winblend = 0, winhighlight = "Normal:NormalFloat" } } },
	},
}

tool["m-demare/hlargs.nvim"] = {
	lazy = true,
	event = "BufRead",
	dependencies = "nvim-treesitter/nvim-treesitter",
	config = function()
		require("hlargs").setup({})
	end,
}

tool["kevinhwang91/nvim-ufo"] = {
	lazy = true,
	event = "BufRead",
	config = require("user.configs.tool.nvim-ufo"),
	dependencies = { { "kevinhwang91/promise-async", lazy = true } },
}

tool["kevinhwang91/nvim-hlslens"] = {
	lazy = true,
	event = "SearchWrapped",
	config = require("user.configs.tool.nvim-hlslens"),
}

tool["chentoast/marks.nvim"] = {
	lazy = true,
	event = "BufRead",
	config = require("user.configs.tool.marks"),
}

-- [ + upper-suffix : go first.
-- [ + lower-suffix : go backward.
-- ] + lower-suffix : go forward.
-- ] + upper-suffix : go last.
tool["echasnovski/mini.bracketed"] = {
	version = false,
	config = function()
		require("mini.bracketed").setup({
			file = { suffix = "v", options = {} },
			comment = { suffix = "a", options = {} },
			oldfile = { suffix = "r", options = {} },
		})
	end,
}

tool["echasnovski/mini.bufremove"] = {
	lazy = true,
	version = false,
	event = { "VeryLazy" },
	cmd = "BufDel",
	config = function()
		require("mini.bufremove").setup()
		-- Keep the template's Alt-q and bufferline close actions on the personal
		-- buffer-removal backend, without loading a second deletion plugin.
		vim.api.nvim_create_user_command("BufDel", function(opts)
			local buf = opts.args ~= "" and (tonumber(opts.args) or vim.fn.bufnr(opts.args)) or 0
			require("mini.bufremove").delete(buf, opts.bang)
		end, { nargs = "?", bang = true, complete = "buffer" })
	end,
}

-- Open files and command output from neovim terminals in your current neovim instance
tool["willothy/flatten.nvim"] = {
	lazy = false,
	-- event = "VeryLazy",
	config = require("user.configs.tool.flatten"),
}

-- tool["LintaoAmons/scratch.nvim"] = {
tool["boomker/scratch.nvim"] = {
	lazy = true,
	event = "VeryLazy",
	config = function()
		require("scratch").setup({
			use_telescope = true,
			file_picker = "telescope", -- "fzflua" | "telescope" | nil
			filetypes = {
				"sh",
				"py",
				"js",
				"go",
				"lua",
				"awk",
				"html",
				"json",
				"toml",
				"yaml",
			},
		})
	end,
}

tool["ThePrimeagen/refactoring.nvim"] = {
	lazy = true,
	event = "VeryLazy",
	dependencies = {
		"nvim-lua/plenary.nvim",
		"nvim-treesitter/nvim-treesitter",
	},
	config = function()
		require("refactoring").setup()
	end,
}

tool["smjonas/inc-rename.nvim"] = {
	lazy = true,
	event = "LspAttach",
	config = function()
		vim.keymap.set("n", "<leader>rs", function()
			return ":IncRename " .. vim.fn.expand("<cword>")
		end, { expr = true, desc = "IncRename" })
		require("inc_rename").setup({
			input_buffer_type = "snacks",
		})
	end,
}

tool["nvim-neo-tree/neo-tree.nvim"] = {
	lazy = true,
	cmd = {
		"Neotree",
	},
	branch = "v3.x",
	dependencies = {
		"nvim-lua/plenary.nvim",
		"nvim-tree/nvim-web-devicons",
		"MunifTanjim/nui.nvim",
		-- "3rd/image.nvim",
	},
	config = require("user.configs.tool.neo-tree"),
}

-- === overwrite plugins config -- ===

tool["nvim-telescope/telescope.nvim"] = {
	lazy = true,
	cmd = "Telescope",
	dependencies = {
		{ "nvim-lua/plenary.nvim" },
		{ "nvim-tree/nvim-web-devicons" },
		{ "jvgrootveld/telescope-zoxide" },
		{ "debugloop/telescope-undo.nvim" },
		{ "jonarrien/telescope-cmdline.nvim" },
		{ "nvim-telescope/telescope-frecency.nvim" },
		{ "nvim-telescope/telescope-live-grep-args.nvim" },
		{ "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
		{
			"FabianWirth/search.nvim",
			config = require("user.configs.tool.search"),
		},
		{
			"DrKJeff16/project.nvim",
			event = { "CursorHold", "CursorHoldI" },
			config = require("tool.project"),
		},
		{
			"aaronhallaert/advanced-git-search.nvim",
			cmd = { "AdvancedGitSearch" },
			dependencies = {
				"tpope/vim-rhubarb",
				"tpope/vim-fugitive",
				"sindrets/diffview.nvim",
			},
		},
	},
}

-- Needs `fzf` installed and in $PATH
tool["ibhagwan/fzf-lua"] = {
	lazy = true,
	cond = (settings.search_backend == "fzf"),
	cmd = "FzfLua",
	config = require("tool.fzf-lua"),
	dependencies = { "nvim-tree/nvim-web-devicons" },
}

--[[
tool["zeioth/garbage-day.nvim"] = {
	lazy = true,
	event = "LspAttach",
}

tool["numToStr/Navigator.nvim"] = {
	lazy = true,
	event = "VeryLazy",
	config = require("user.configs.tool.navigator"),
}

tool["amitds1997/remote-nvim.nvim"] = {
	lazy = true,
	cmd = { "RemoteStart", "RemoteStop", "RemoteInfo", "RemoteCleanup", "RemoteConfigDel", "RemoteLog" },
	version = "*",
	dependencies = {
		"nvim-lua/plenary.nvim", -- For standard functions
		"MunifTanjim/nui.nvim", -- To build the plugin UI
		"nvim-telescope/telescope.nvim", -- For picking b/w different remote methods
	},
	config = require("user.configs.tool.remote-nvim"),
}

tool["nvim-tree/nvim-tree.lua"] = {
    lazy = true,
    cmd = {
        "NvimTreeToggle",
        "NvimTreeOpen",
        "NvimTreeFindFile",
        "NvimTreeFindFileToggle",
        "NvimTreeRefresh",
    },
    config = require("user.configs.tool.nvim-tree"),
}

--]]

return tool
