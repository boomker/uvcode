local M = {}
local with_hidden_cursor = require("user.flash_cursor")

local function valid(picker)
	return picker.manager
		and picker.results_win
		and vim.api.nvim_win_is_valid(picker.results_win)
		and vim.api.nvim_win_get_buf(picker.results_win) == picker.results_bufnr
end

local function from_bottom(picker)
	if picker.prompt_win and vim.api.nvim_win_is_valid(picker.prompt_win) then
		local prompt_row = vim.api.nvim_win_get_position(picker.prompt_win)[1]
		local results_row = vim.api.nvim_win_get_position(picker.results_win)[1]
		return prompt_row > results_row + vim.api.nvim_win_get_height(picker.results_win) / 2
	end
	return picker.sorting_strategy == "descending"
end

-- Telescope pads descending results with empty rows. Its entry manager, rather
-- than a line-start regex, tells us which rows are actually selectable.
function M.matches(picker)
	if not valid(picker) then
		return {}
	end
	local info = vim.fn.getwininfo(picker.results_win)[1]
	local last = math.min(info.botline, vim.api.nvim_buf_line_count(picker.results_bufnr))
	local lines = vim.api.nvim_buf_get_lines(picker.results_bufnr, info.topline - 1, last, false)
	local matches = {}
	for index, line in ipairs(lines) do
		local row = info.topline + index - 2
		local entry = picker.manager:get_entry(picker:get_index(row))
		for _, prefix in ipairs({ picker.selection_caret, picker.entry_prefix }) do
			if type(prefix) == "string" and vim.startswith(line, prefix) then
				line = line:sub(#prefix + 1)
				break
			end
		end
		if entry and line:find("%S") then
			matches[#matches + 1] = {
				win = picker.results_win,
				pos = { row + 1, 0 },
				end_pos = { row + 1, 0 },
				entry = entry,
			}
		end
	end
	return matches
end

function M.options(picker)
	local function select(match)
		if valid(picker) and picker.manager:get_entry(picker:get_index(match.pos[1] - 1)) == match.entry then
			picker:set_selection(match.pos[1] - 1)
		end
	end
	local opts
	opts = {
		pattern = "",
		continue = false,
		labels = "sdfjklnmvcxuiowerhgbzpq",
		search = {
			mode = "search",
			max_length = 0,
			exclude = {
				function(win)
					return win ~= picker.results_win
				end,
			},
		},
		label = {
			after = { 0, 0 },
			before = false,
			style = "overlay",
			uppercase = true,
			exclude = "",
			reuse = "none",
			distance = false,
			format = function(ctx)
				return { { ctx.match.label .. (ctx.match.label2 or ""), "FlashLabel" } }
			end,
		},
		highlight = { backdrop = false, matches = false },
		prompt = { enabled = false },
		matcher = function(win)
			return win == picker.results_win and M.matches(picker) or {}
		end,
		labeler = function(matches, state)
			local bottom = from_bottom(picker)
			table.sort(matches, function(a, b)
				if bottom then
					return a.pos[1] > b.pos[1]
				end
				return a.pos[1] < b.pos[1]
			end)
			local labels = state:labels()
			for index, match in ipairs(matches) do
				if #matches > #labels then
					match.label = labels[math.floor((index - 1) / #labels) + 1]
					match.label2 = labels[(index - 1) % #labels + 1]
				else
					match.label = labels[index]
					match.label2 = nil
				end
			end
		end,
		action = function(match, state)
			if not match.label2 then
				return select(match)
			end
			-- Large windows keep every visible entry reachable with two keys.
			state:hide()
			with_hidden_cursor(require("flash").jump, vim.tbl_extend("force", opts, {
				matcher = function(win)
					return vim.tbl_filter(function(candidate)
						return candidate.win == win and candidate.label == match.label
					end, state.results)
				end,
				labeler = function(matches)
					for _, candidate in ipairs(matches) do
						candidate.label = candidate.label2
						candidate.label2 = nil
					end
				end,
				action = select,
			}))
		end,
	}
	return opts
end

function M.jump(prompt_bufnr)
	local picker = require("telescope.actions.state").get_current_picker(prompt_bufnr)
	if not picker or #M.matches(picker) == 0 then
		return
	end
	with_hidden_cursor(require("flash").jump, M.options(picker))
end

return M
