-- Run from the repository root: nvim --headless -u NONE -l tests/python_env_spec.lua
local repo = vim.fn.getcwd()
vim.opt.rtp:prepend(repo)
local env = require("user.python_env")
local base = vim.fs.normalize(vim.fn.tempname())
vim.fn.mkdir(base, "p")
base = assert(vim.uv.fs_realpath(base))
local suffix = vim.fn.has("win32") == 1 and "/Scripts/python.exe" or "/bin/python"
local function venv(root, name)
	local path = root .. "/" .. (name or ".venv")
	vim.fn.mkdir(vim.fs.dirname(path .. suffix), "p")
	vim.fn.writefile({ "home = test" }, path .. "/pyvenv.cfg")
	vim.fn.writefile({ "#!/bin/sh", "exit 0" }, path .. suffix)
	vim.fn.setfperm(path .. suffix, "rwx------")
	return path .. suffix
end
local function check(name, fn)
	local ok, err = xpcall(fn, debug.traceback)
	if not ok then
		io.stderr:write("FAIL " .. name .. "\n" .. err .. "\n")
		vim.cmd("cquit 1")
	end
	print("PASS " .. name)
end

local first = base .. "/first"
local second = base .. "/second"
local first_python = venv(first)
local second_python = venv(second, "venv")
vim.fn.mkdir(first .. "/tools/python", "p")
vim.fn.writefile({ "[project]" }, first .. "/pyproject.toml")

check("local virtualenv is found from a directory and deeply nested Python file", function()
	assert(env.find(first).python == first_python)
	assert(env.find(first .. "/tools/python/job.py").python == first_python)
	assert(env.find(second).python == second_python)
	assert(env.find("diffview://null") == nil)
end)

check("a nested project cannot borrow its parent's virtualenv", function()
	vim.fn.mkdir(first .. "/separate", "p")
	vim.fn.writefile({ "[project]" }, first .. "/separate/pyproject.toml")
	assert(env.find(first .. "/separate/job.py") == nil)
end)

local selected
local activations = 0
package.loaded["venv-selector"] = {
	python = function()
		return selected
	end,
}
package.loaded["venv-selector.uv2"] = {
	is_uv_buffer = function()
		return false
	end,
}
package.loaded["venv-selector.cached_venv"] = { ensure_cached_venv_activated = function() end }
package.loaded["venv-selector.venv"] = {
	activate_for_buffer = function(python, kind, buf, opts)
		assert(kind == "venv" and opts.save_cache == false)
		selected = python
		vim.b[buf].venv_selector_last_python = python
		activations = activations + 1
	end,
}
local function buffer(file)
	local buf = vim.api.nvim_create_buf(true, false)
	vim.api.nvim_buf_set_name(buf, file)
	vim.api.nvim_set_current_buf(buf)
	vim.bo[buf].filetype = "python"
	return buf
end

check("first use selects the project default without replacing the Python provider", function()
	vim.g.python3_host_prog = "/independent/provider/python"
	buffer(first .. "/tools/python/job.py")
	env.activate()
	assert(selected == first_python and activations == 1, vim.inspect({ selected, first_python, activations }))
	assert(vim.g.python3_host_prog == "/independent/provider/python")
end)

check("manual selections survive a new buffer and switching projects", function()
	local manual = venv(first, "custom-env")
	selected = manual
	vim.b.venv_selector_last_python = manual
	env.remember()
	buffer(first .. "/tools/python/other.py")
	env.activate()
	assert(selected == manual)
	buffer(second .. "/job.py")
	env.activate()
	assert(selected == second_python)
	buffer(first .. "/tools/python/third.py")
	env.activate()
	assert(selected == manual)
end)

check("LSP initialization gets the project interpreter and preserves explicit choices", function()
	local config = { root_dir = second, settings = {} }
	env.before_init(nil, config)
	assert(config.settings.python.pythonPath == second_python)
	config.settings.python.pythonPath = "/explicit/interpreter"
	env.before_init(nil, config)
	assert(config.settings.python.pythonPath == "/explicit/interpreter")
end)

check("explicit deactivation and inline uv scripts skip automatic selection", function()
	local before = activations
	vim.b.venv_selector_disabled = true
	env.activate()
	local config = { root_dir = first, settings = {} }
	env.before_init(nil, config)
	assert(config.settings.python == nil)
	vim.b.venv_selector_disabled = nil
	package.loaded["venv-selector.uv2"].is_uv_buffer = function()
		return true
	end
	env.activate()
	assert(activations == before)
end)

check("saved selector choices take precedence over automatic defaults", function()
	package.loaded["venv-selector.uv2"].is_uv_buffer = function()
		return false
	end
	local manual = venv(second, "saved-env")
	buffer(second .. "/saved.py")
	package.loaded["venv-selector.cached_venv"].ensure_cached_venv_activated = function(buf)
		selected = manual
		vim.b[buf].venv_selector_last_python = manual
		env.remember()
	end
	env.activate()
	assert(selected == manual)
end)
