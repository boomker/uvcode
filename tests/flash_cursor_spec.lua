-- Run from the repository: nvim --headless -u NONE -i NONE -l tests/flash_cursor_spec.lua
vim.opt.rtp:prepend(vim.fn.getcwd())
local with_hidden_cursor = require("user.flash_cursor")
local guicursor = "n-v-c:block,i-ci:ver25"
vim.o.guicursor = guicursor

local result = with_hidden_cursor(function(value)
	assert(vim.o.guicursor == "a:FlashHiddenCursor")
	assert(vim.api.nvim_get_hl(0, { name = "FlashHiddenCursor" }).blend == 100)
	return value
end, "selected")
assert(result == "selected")
assert(vim.o.guicursor == guicursor, "cursor was not restored after selection")

with_hidden_cursor(function()
	with_hidden_cursor(function() end)
	assert(vim.o.guicursor == "a:FlashHiddenCursor", "nested selection restored the cursor too early")
end)
assert(vim.o.guicursor == guicursor, "cursor was not restored after nested selection")

local ok, err = pcall(with_hidden_cursor, function()
	error("selection failed")
end)
assert(not ok and tostring(err):find("selection failed", 1, true))
assert(vim.o.guicursor == guicursor, "cursor was not restored after an error")

print("3 Flash cursor checks passed")
