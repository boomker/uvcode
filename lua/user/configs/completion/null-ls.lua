return function()
	local null_ls = require("null-ls")
	local btns = null_ls.builtins
	local yamllint = require("mason.settings").current.install_root_dir
		.. "/bin/yamllint"
		.. (vim.fn.has("win32") == 1 and ".cmd" or "")

	---Return formatter args required by `extra_args`
	---@param formatter_name string
	---@return table|nil
	local function formatter_args(formatter_name)
		local ok, args = pcall(require, "user.configs.formatters." .. formatter_name)
		if not ok then
			args = require("completion.formatters." .. formatter_name)
		end
		return args
	end

	---@param params table
	---@return string[]
	local function yamllint_args(params)
		local buf_dir = vim.fs.dirname(params.bufname)
		local config = vim.fs.find({
			".yamllint",
			".yamllint.yml",
			".yamllint.yaml",
			"yamllint.yml",
			"yamllint.yaml",
		}, {
			path = buf_dir,
			upward = true,
		})[1]

		local args = { "--format", "parsable" }
		if config then
			vim.list_extend(args, { "--config-file", config })
		end
		table.insert(args, "-")
		return args
	end

	-- Please set additional flags for the supported servers here
	-- Don't specify any config here if you are using the default one.
	local sources = {
		--[[
        btns.formatting.clang_format.with({
			filetypes = { "c", "cpp", "objc", "objcpp", "cs", "cuda", "proto" },
			extra_args = formatter_args("clang_format"),
		}),
		btns.formatting.prettier.with({
			filetypes = {
				-- "sh",
				"js",
				"ts",
				"vue",
				"css",
				"scss",
				"html",
				"yaml",
				"toml",
				"markdown",
				"typescript",
				"javascript",
				"typescriptreact",
				"javascriptreact",
			},
		}),
        ]]
		btns.diagnostics.yamllint.with({
			command = yamllint,
			args = yamllint_args,
			runtime_condition = function()
				return vim.fn.executable(yamllint) == 1
			end,
		}),
	}
	require("modules.utils").load_plugin("null-ls", {
		border = "rounded",
		debug = false,
		log_level = "warn",
		update_in_insert = false,
		sources = sources,
		default_timeout = require("core.settings").format_timeout,
	})

	-- Install the configured linter without registering unrelated sources or formatters.
	require("mason-null-ls").setup({
		ensure_installed = { "yamllint" },
		automatic_installation = false,
		handlers = { function() end },
	})

	-- Setup usercmd to register/deregister available source(s)
	local function _gen_completion()
		local sources_cont = null_ls.get_source({
			filetype = vim.bo.filetype,
		})
		local completion_items = {}
		for _, server in pairs(sources_cont) do
			table.insert(completion_items, server.name)
		end
		return completion_items
	end
	vim.api.nvim_create_user_command("NullLsToggle", function(opts)
		if vim.tbl_contains(_gen_completion(), opts.args) then
			null_ls.toggle({ name = opts.args })
		else
			vim.notify(
				string.format("[Null-ls] Unable to find any registered source named [%s].", opts.args),
				vim.log.levels.ERROR,
				{ title = "Null-ls Internal Error" }
			)
		end
	end, {
		nargs = 1,
		complete = _gen_completion,
	})

	require("completion.formatting").configure_format_on_save()
end
