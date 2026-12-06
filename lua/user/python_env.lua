local M = {}
local selections = {}
local active_root
local markers =
	{ ".git", "pyproject.toml", "pyrightconfig.json", "Pipfile", "requirements.txt", "setup.py", "setup.cfg" }

-- Stop at the nearest project boundary instead of borrowing another project's venv.
function M.find(start)
	if not start or start == "" or start:match("^%w[%w+.-]*://") then
		return
	end
	local dir = vim.fs.normalize(vim.fn.fnamemodify(start, ":p"))
	if dir ~= "/" and not dir:match("^%a:/$") then
		dir = dir:gsub("/$", "")
	end
	if vim.fn.isdirectory(dir) == 0 then
		dir = vim.fs.dirname(dir)
	end
	while dir and dir ~= "" do
		for _, name in ipairs({ ".venv", "venv" }) do
			local venv = dir .. "/" .. name
			local python = venv .. (vim.fn.has("win32") == 1 and "/Scripts/python.exe" or "/bin/python")
			if vim.fn.filereadable(venv .. "/pyvenv.cfg") == 1 and vim.fn.executable(python) == 1 then
				return { root = dir, venv = venv, python = python }
			end
		end
		for _, name in ipairs(markers) do
			if vim.uv.fs_stat(dir .. "/" .. name) then
				return
			end
		end
		local parent = vim.fs.dirname(dir)
		if parent == dir then
			return
		end
		dir = parent
	end
end

function M.remember()
	local file = vim.api.nvim_buf_get_name(0)
	local env = M.find(file ~= "" and file or vim.fn.getcwd())
	local root = env and env.root or (file ~= "" and vim.fs.root(file, markers) or active_root)
	local python = require("venv-selector").python()
	if root and python then
		selections[root] = python
	end
end

function M.activate(start)
	local buf = vim.api.nvim_get_current_buf()
	if vim.b[buf].venv_selector_disabled or (not start and vim.bo[buf].buftype ~= "") then
		return
	end
	if vim.bo[buf].filetype == "python" and require("venv-selector.uv2").is_uv_buffer(buf) then
		return
	end
	local file = vim.api.nvim_buf_get_name(buf)
	local env = M.find(start or (file ~= "" and file or vim.fn.getcwd()))
	if not env then
		return
	end
	if vim.bo[buf].filetype == "python" then
		-- LspAttach makes the workspace root available to the selector's saved choices.
		require("venv-selector.cached_venv").ensure_cached_venv_activated(buf)
	end
	local python = vim.b[buf].venv_selector_last_python or selections[env.root] or env.python
	if vim.fn.executable(python) ~= 1 then
		python = env.python
	end
	active_root = env.root
	selections[env.root] = python
	-- Automatic defaults must not overwrite the selector's saved manual choices.
	require("venv-selector.venv").activate_for_buffer(python, "venv", buf, { save_cache = false })
end

function M.before_init(_, config)
	if vim.b.venv_selector_disabled then
		return
	end
	local env = M.find(config.root_dir)
	if not env then
		return
	end
	config.settings = config.settings or {}
	config.settings.python = config.settings.python or {}
	config.settings.python.pythonPath = config.settings.python.pythonPath or selections[env.root] or env.python
end

function M.setup()
	local group = vim.api.nvim_create_augroup("UserProjectPython", { clear = true })
	local pending = false
	local function schedule()
		if pending then
			return
		end
		pending = true
		vim.schedule(function()
			pending = false
			M.activate()
		end)
	end
	vim.api.nvim_create_autocmd({ "BufEnter", "DirChanged", "FileType", "LspAttach" }, {
		group = group,
		callback = schedule,
	})
	vim.schedule(function()
		-- A GUI may pass a target before its buffer or working directory is ready.
		if vim.api.nvim_buf_get_name(0) == "" then
			local arg = vim.fn.argv(0)
			if type(arg) == "string" and vim.uv.fs_stat(arg) then
				M.activate(arg)
				return
			end
		end
		M.activate()
	end)
end

return M
