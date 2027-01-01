local M = {}
local current
local function now()
	return vim.uv.hrtime() / 1e6
end
local bars = { "▁", "▂", "▃", "▄", "▅", "▆", "▇", "█" }

local function refresh()
	local lualine = package.loaded["lualine.components.wpm"] and package.loaded.lualine
	if lualine and lualine.refresh then
		lualine.refresh({ place = { "statusline" } })
	else
		vim.cmd.redrawstatus()
	end
end

local function tick(s)
	if current ~= s then
		return
	end
	s.timer = nil
	local stats = s.measure(now())
	if stats.idle then
		s.history = {}
		if s.daily then
			s.daily()
		end
	else
		if s.options.sparkline then
			table.insert(s.history, bars[math.min(8, 1 + math.floor(stats.wpm / 15))])
			if #s.history > 8 then
				table.remove(s.history, 1)
			end
		end
		s.timer = vim.defer_fn(function()
			tick(s)
		end, s.options.update_ms)
	end
	refresh()
end

local function input(s)
	local char = vim.v.char
	if
		vim.o.paste
		or vim.fn.reg_executing() ~= ""
		or vim.fn.pumvisible() == 1
		or vim.fn.mode(1) ~= "i"
		or char == ""
		or char:find("[%c]")
	then
		return
	end
	local count = vim.fn.strchars(char)
	local stats = s.measure(now(), count)
	if s.daily then
		s.daily(count, stats.wpm)
	end
	if not s.timer then
		s.timer = vim.defer_fn(function()
			tick(s)
		end, 0)
	end
end

function M.teardown()
	local s = current
	if not s then
		return
	end
	current = nil
	vim.api.nvim_del_augroup_by_id(s.group)
	if s.timer and not s.timer:is_closing() then
		s.timer:close()
	end
	if s.daily then
		s.daily()
	end
end

local function palette(colors)
	if colors == nil or colors == false then
		return
	end
	if colors == true then
		colors = { [0] = "#e06c75", [40] = "#e5c07b", [80] = "#98c379" }
	end
	assert(type(colors) == "table" and colors[0], "colors must be boolean or a palette starting at 0 WPM")
	local levels = {}
	for speed, fg in pairs(colors) do
		assert(type(speed) == "number" and speed >= 0 and speed < math.huge, "expected a nonnegative WPM threshold")
		assert(type(fg) == "string" and fg:match("^#%x%x%x%x%x%x$"), "expected a #RRGGBB foreground")
		table.insert(levels, { speed = speed, fg = fg })
	end
	table.sort(levels, function(a, b)
		return a.speed > b.speed
	end)
	return levels
end

function M.setup(opts)
	local options =
		vim.tbl_extend("force", { window_ms = 10000, update_ms = 250, hide_idle = true, unit = "wpm" }, opts or {})
	for _, key in ipairs({ "window_ms", "update_ms" }) do
		local n = options[key]
		assert(
			type(n) == "number" and n > 0 and n <= 2147483647 and n % 1 == 0,
			key .. " must be a positive integer up to 2147483647"
		)
	end
	assert(options.unit == "wpm" or options.unit == "cpm", "expected wpm or cpm")
	local levels = palette(options.colors)
	M.teardown()
	local s = {
		options = options,
		levels = levels,
		history = {},
		measure = require("wpm.meter")(options.window_ms),
		group = vim.api.nvim_create_augroup("WpmTyping", {}),
		daily = options.daily and require("wpm.daily")(),
	}
	current = s
	if levels then
		local function highlights()
			for i, level in ipairs(levels) do
				level.group = "WpmSpeed" .. i
				vim.api.nvim_set_hl(0, level.group, { fg = level.fg })
			end
		end
		highlights()
		vim.api.nvim_create_autocmd("ColorScheme", { group = s.group, callback = highlights })
	end
	vim.api.nvim_create_autocmd("InsertCharPre", {
		group = s.group,
		callback = function()
			input(s)
		end,
	})
	vim.api.nvim_create_autocmd("VimLeavePre", { group = s.group, callback = M.teardown })
end

function M.ensure()
	if not current then
		M.setup()
	end
end

function M.stats()
	if current then
		return current.measure(now())
	end
	return { wpm = 0, cpm = 0, best = 0, average = 0, characters = 0, idle = true }
end

local function format(s)
	if not current then
		return ""
	end
	local o = current.options
	if o.hide_idle and s.idle then
		return ""
	end
	local parts = {}
	if o.sparkline and #current.history > 0 then
		table.insert(parts, table.concat(current.history))
	end
	table.insert(parts, string.format("%.0f %s", s[o.unit], o.unit:upper()))
	local factor = o.unit == "cpm" and 5 or 1
	if o.average then
		table.insert(parts, string.format("avg %.0f", s.average * factor))
	end
	if o.best then
		table.insert(parts, string.format("best %.0f", s.best * factor))
	end
	return table.concat(parts, " ")
end

function M.get()
	return format(M.stats())
end

M.provider = M.get

local function level_for(wpm)
	if current and current.levels then
		for _, level in ipairs(current.levels) do
			if wpm >= level.speed then
				return level
			end
		end
	end
end

function M.color()
	local level = level_for(M.stats().wpm)
	if level then
		return { fg = level.fg }
	end
end

function M.heirline()
	M.ensure()
	return { provider = M.provider, hl = M.color }
end

-- Native statusline syntax, also accepted by MiniStatusline.combine_groups.
function M.statusline()
	local stats = M.stats()
	local text = format(stats)
	local level = level_for(stats.wpm)
	if text == "" or not level then
		return text
	end
	return "%#" .. level.group .. "#" .. text .. "%*"
end
return M
