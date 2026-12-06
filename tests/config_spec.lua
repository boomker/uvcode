-- Run from the repository root: nvim --headless -u NONE -l tests/config_spec.lua
local repo = vim.fn.getcwd()
vim.opt.rtp:prepend(repo)
package.path = repo .. "/lua/modules/configs/?.lua;" .. package.path

local function check(name, fn)
	local ok, err = xpcall(fn, debug.traceback)
	if not ok then
		io.stderr:write("FAIL " .. name .. "\n" .. err .. "\n")
		vim.cmd("cquit 1")
	end
	print("PASS " .. name)
end

local utils = require("modules.utils")
check("optional config errors are not silently discarded", function()
	assert(utils.require_optional("user.configs.nonexistent_test") == nil)
	package.preload["user.configs.broken_test"] = function()
		require("missing_dependency_of_existing_config")
	end
	local ok, err = pcall(utils.require_optional, "user.configs.broken_test")
	assert(not ok and tostring(err):find("missing_dependency_of_existing_config", 1, true))
end)

check("personal dependency lists replace template defaults", function()
	local settings = require("core.settings")
	assert(vim.list_contains(settings.lsp_deps, "basedpyright"))
	assert(not vim.list_contains(settings.lsp_deps, "zuban"))
	assert(not vim.list_contains(settings.lsp_deps, "pyrefly"))
	assert(type(settings.treesitter_deps) == "table")
	local seen = {}
	for _, name in ipairs(settings.lsp_deps) do
		assert(not seen[name], "duplicate language server: " .. name)
		seen[name] = true
	end
end)

check("Go templates have filetype detection without changing C or YAML detection", function()
	require("user.filetypes")
	for _, ft in ipairs({ "gotmpl", "gohtmltmpl", "gotexttmpl" }) do
		assert(vim.filetype.match({ filename = "view." .. ft }) == ft)
	end
	for _, filename in ipairs({ "docker-compose.yml", ".gitlab-ci.yml", "values.yaml" }) do
		assert(vim.filetype.match({ filename = filename }) == "yaml")
	end
	assert(vim.filetype.match({ filename = "main.c" }) == "c")
	assert(vim.filetype.match({ filename = "main.cpp" }) == "cpp")
end)

check("structured setup runs once and does not re-enter itself", function()
	local count = 0
	package.loaded["test_plugin"] = {
		setup = function(opts)
			count = count + 1
			assert(opts.personal)
		end,
	}
	package.loaded["user.configs.ui.test_plugin"] = assert(
		loadstring(
			'return function() require("modules.utils").load_plugin("test_plugin", { personal = true }) end',
			"@" .. repo .. "/lua/user/configs/ui/test_plugin.lua"
		)
	)()
	utils.plugin_config("ui.test_plugin")()
	assert(count == 1)
end)

check("structured option tables override flat options", function()
	local received
	package.loaded["test_plugin"].setup = function(opts)
		received = opts
	end
	package.loaded["user.configs.ui.test_plugin"] = { personal = true }
	package.loaded["user.configs.test_plugin"] = { personal = false }
	assert(
		loadstring(
			'require("modules.utils").load_plugin("test_plugin", { base = true })',
			"@" .. repo .. "/lua/modules/configs/ui/test_plugin.lua"
		)
	)()
	assert(received.personal and received.base)
end)

local settings = require("core.settings")
settings.format_notify = false
local formatting = require("completion.formatting")
local real_get_clients = vim.lsp.get_clients
local requests = {}
local function client(name, id)
	return {
		name = name,
		id = id,
		offset_encoding = "utf-16",
		supports_method = function(self, method, bufnr)
			assert(self.name == name and method == "textDocument/formatting")
			assert(bufnr == nil or vim.api.nvim_buf_is_valid(bufnr))
			return true
		end,
		request_sync = function(self, method, params, timeout, bufnr)
			assert(self.name == name and method == "textDocument/formatting")
			requests[#requests + 1] = { name = name, timeout = timeout, bufnr = bufnr, uri = params.textDocument.uri }
			return {
				result = {
					{
						range = { start = { line = 0, character = 0 }, ["end"] = { line = 0, character = 3 } },
						newText = "formatted",
					},
				},
			}
		end,
	}
end

check("one formatter edits the requested buffer using the configured timeout", function()
	local target = vim.api.nvim_create_buf(true, false)
	vim.api.nvim_buf_set_name(target, repo .. "/format-target.json")
	vim.api.nvim_buf_set_lines(target, 0, -1, false, { "raw" })
	vim.bo[target].filetype = "json"
	local other = vim.api.nvim_create_buf(true, false)
	vim.api.nvim_set_current_buf(other)
	vim.lsp.get_clients = function(opts)
		assert(opts.bufnr == target)
		return { client("jsonls", 2), client("dprint", 3), client("null-ls", 4), client("clangd", 1) }
	end
	formatting.format({ bufnr = target })
	assert(#requests == 1 and requests[1].name == "null-ls")
	assert(requests[1].timeout == settings.format_timeout and requests[1].bufnr == target)
	assert(requests[1].uri == vim.uri_from_bufnr(target))
	assert(vim.api.nvim_buf_get_lines(target, 0, 1, false)[1] == "formatted")
	assert(vim.api.nvim_get_current_buf() == other)
	vim.api.nvim_buf_delete(target, { force = true })
end)

check("save formatting honors the personal YAML block", function()
	local buf = vim.api.nvim_create_buf(true, false)
	vim.api.nvim_set_current_buf(buf)
	vim.bo[buf].filetype = "yaml"
	vim.lsp.get_clients = function()
		return { client("yamlls", 1) }
	end
	local before = #requests
	formatting.configure_format_on_save()
	vim.api.nvim_exec_autocmds("BufWritePre", { buffer = buf })
	assert(#requests == before)
	formatting.disable_format_on_save(true)
end)
vim.lsp.get_clients = real_get_clients

check("file directory changes skip virtual Diffview buffers", function()
	require("user.event")
	local previous_directory = vim.fn.getcwd()
	local virtual = vim.api.nvim_create_buf(false, false)
	vim.api.nvim_buf_set_name(virtual, "diffview://null")
	vim.v.errmsg = ""
	vim.api.nvim_set_current_buf(virtual)
	assert(vim.v.errmsg == "" and vim.fn.getcwd() == previous_directory)
	local file = vim.api.nvim_create_buf(true, false)
	vim.api.nvim_buf_set_name(file, repo .. "/tests/config_spec.lua")
	vim.api.nvim_set_current_buf(file)
	assert(vim.fn.getcwd() == repo .. "/tests")
	vim.cmd.lcd(vim.fn.fnameescape(previous_directory))
end)
