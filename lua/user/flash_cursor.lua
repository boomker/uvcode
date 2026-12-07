return function(callback, ...)
	local guicursor = vim.o.guicursor
	-- TUI cursors are drawn separately from Flash's label highlights.
	vim.api.nvim_set_hl(0, "FlashHiddenCursor", { reverse = true, blend = 100 })
	vim.o.guicursor = "a:FlashHiddenCursor"
	local ok, result = pcall(callback, ...)
	vim.o.guicursor = guicursor
	if not ok then
		error(result, 0)
	end
	return result
end
