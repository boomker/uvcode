-- Run from the config root: nvim --headless -u NONE -l tests/mason_exit_spec.lua
local repo = vim.fn.getcwd()
local mason = vim.fn.stdpath("data") .. "/site/lazy/mason.nvim"
assert(vim.fn.filereadable(mason .. "/lua/mason/init.lua") == 1, "Install mason.nvim before running this test")
vim.opt.rtp:prepend(repo)
vim.opt.rtp:prepend(mason)
package.path = package.path .. ";" .. repo .. "/lua/modules/configs/?.lua"
require("completion.mason").setup()

local terminator = package.loaded["mason-core.terminator"]
assert(terminator, "Mason must load shutdown cleanup before an update can remove its files")
local callbacks = {}
local handle = { package = { name = "shutdown-regression-test" }, closed = false, terminated = false }
function handle:is_closed()
	return self.closed
end
function handle.once(_, event, callback)
	callbacks[event] = callbacks[event] or {}
	table.insert(callbacks[event], callback)
end
function handle:terminate()
	self.terminated = true
	self.closed = true
	for _, callback in ipairs(callbacks.closed or {}) do
		callback()
	end
end
function handle.kill(_)
	error("A gracefully closed installation must not be killed")
end
terminator.register(handle)

-- Model an unavailable plugin directory without modifying the installation.
vim.opt.rtp:remove(mason)
if vim.loader then
	vim.loader.reset(mason)
end
vim.v.errmsg = ""
vim.api.nvim_exec_autocmds("VimLeavePre", {})
assert(vim.v.errmsg == "", vim.v.errmsg)
assert(handle.terminated and handle.closed, "Shutdown must still terminate active installations")
print("PASS Mason shutdown works after its runtime path becomes unavailable")
