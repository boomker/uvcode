-- Run from the repository: nvim --headless -u NONE -l tests/telescope_pick_spec.lua
vim.opt.rtp:prepend(vim.fn.getcwd())
local plugins = vim.fn.stdpath("data") .. "/site/lazy/"
for _, name in ipairs({ "plenary.nvim", "telescope.nvim", "flash.nvim" }) do
	vim.opt.rtp:append(plugins .. name)
end
vim.o.lines = 80
vim.o.columns = 160
require("telescope").setup({})
require("flash").setup({})

local pick = require("user.telescope_pick")
local picker
local state
local passed = 0
local function close()
	if state then
		state:hide()
		state = nil
	end
	if picker and vim.api.nvim_win_is_valid(picker.prompt_win) then
		require("telescope.actions").close(picker.prompt_bufnr)
	end
	picker = nil
	vim.cmd.stopinsert()
end

local function open(position, strategy, entries, entry_maker)
	close()
	picker = require("telescope.pickers").new({
		sorting_strategy = strategy,
		layout_strategy = "horizontal",
		layout_config = { width = 0.8, height = 0.9, prompt_position = position },
		previewer = false,
	}, {
		prompt_title = "Flash picker regression",
		finder = require("telescope.finders").new_table({ results = entries, entry_maker = entry_maker }),
		sorter = require("telescope.sorters").get_generic_fuzzy_sorter(),
	})
	picker:find()
	assert(
		vim.wait(3000, function()
			return picker.manager and picker.manager:num_results() == #entries and picker.results_win ~= nil
		end),
		"picker results did not finish"
	)
	vim.cmd.redraw()
	return picker
end

local function flash()
	state = require("flash.state").new(pick.options(picker))
	state:show()
	return state.results
end

local function check(name, fn)
	local ok, err = xpcall(fn, debug.traceback)
	close()
	assert(ok, name .. ": " .. tostring(err))
	passed = passed + 1
	print("PASS " .. name)
end

check("descending padding is excluded and bottom prompt labels start at the bottom", function()
	open("bottom", "descending", { "one", "two", "three" })
	local matches = flash()
	assert(#matches == 3, "padding received labels")
	local labels = state:labels()
	for index, match in ipairs(matches) do
		assert(match.label == labels[index], "configured label order was not preserved")
	end
	assert(matches[1].pos[1] > matches[2].pos[1] and matches[2].pos[1] > matches[3].pos[1])
	for _, match in ipairs(matches) do
		assert(match.win == picker.results_win)
		assert(picker.manager:get_entry(picker:get_index(match.pos[1] - 1)) == match.entry)
	end
	local marks = vim.api.nvim_buf_get_extmarks(picker.results_bufnr, state.ns, 0, -1, { details = true })
	assert(#marks == 3, "Flash rendered labels outside the actual results")
end)

check("prompt geometry determines ordering independently of Telescope sorting", function()
	for _, layout in ipairs({ { "top", "descending", true }, { "bottom", "ascending", false } }) do
		open(layout[1], layout[2], { "one", "two", "three" })
		local matches = flash()
		assert(matches[1].label == state:labels()[1])
		assert((matches[1].pos[1] < matches[2].pos[1]) == layout[3])
	end
end)

check("empty results do not open Flash or label any rows", function()
	open("bottom", "descending", {})
	assert(#pick.matches(picker) == 0)
	assert(pick.jump(picker.prompt_bufnr) == nil)
end)

check("blank entry displays are skipped even when they have a selection caret", function()
	open("bottom", "descending", { "visible", "blank", "spaces" }, function(value)
		return { value = value, ordinal = value, display = value == "visible" and value or "   " }
	end)
	picker:set_selection(picker:get_row(2))
	local matches = flash()
	assert(#matches == 1 and matches[1].entry.value == "visible")
	assert(matches[1].label == state:labels()[1])
end)

check("jump selects the entry and rejects a stale result after asynchronous replacement", function()
	open("bottom", "descending", { "one", "two", "three" })
	local opts = pick.options(picker)
	local matches = flash()
	opts.action(matches[3], state)
	assert(picker:get_selection() == matches[3].entry)
	local selected = picker:get_selection()
	local stale = vim.tbl_extend("force", matches[1], { entry = {} })
	opts.action(stale, state)
	assert(picker:get_selection() == selected, "a replaced entry was selected")
end)

check("labels are restricted to visible entries and large lists remain reachable", function()
	local entries = {}
	for index = 1, 120 do
		entries[index] = string.format("result %03d", index)
	end
	open("bottom", "descending", entries)
	local matches = flash()
	local alphabet = state:labels()
	assert(#matches > #alphabet and #matches < #entries)
	local info = vim.fn.getwininfo(picker.results_win)[1]
	local labels = {}
	for _, match in ipairs(matches) do
		assert(match.pos[1] >= info.topline and match.pos[1] <= info.botline)
		local label = match.label .. match.label2
		assert(not labels[label], "duplicate label: " .. label)
		labels[label] = true
	end
	assert(matches[1].label .. matches[1].label2 == alphabet[1] .. alphabet[1])
	assert(matches[#alphabet + 1].label .. matches[#alphabet + 1].label2 == alphabet[2] .. alphabet[1])
end)

print(string.format("%d Telescope/Flash checks passed", passed))
