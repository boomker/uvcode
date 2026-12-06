local options = {
	autochdir = true,
	expandtab = true,
	winblend = 0,
	scrolloff = 5,
	softtabstop = 4,
	sidescrolloff = 5,
	-- laststatus = 2,
}

-- Keep the provider independent of the shell PATH and project virtualenvs.
local global = require("core.global")
local python = global.vim_path .. (global.is_windows and "/.venv/Scripts/python.exe" or "/.venv/bin/python")
if vim.g.python3_host_prog == nil and vim.fn.executable(python) == 1 then
	vim.g.python3_host_prog = python
end

return options
