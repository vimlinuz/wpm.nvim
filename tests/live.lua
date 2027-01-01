vim.env.XDG_STATE_HOME = vim.fn.tempname()
vim.fn.mkdir(vim.fn.stdpath("state"), "p")
local wpm = require("wpm")
local line = require("lualine")
line.setup({
	options = { icons_enabled = false, theme = "auto" },
	sections = { lualine_x = { "wpm", { "wpm", color = { fg = "#abcdef" } } } },
})
assert(wpm.stats().idle)
wpm.setup({
	window_ms = 500,
	update_ms = 25,
	average = true,
	best = true,
	colors = { [0] = "#112233", [120] = "#445566" },
	sparkline = true,
	daily = true,
})
local ticks = {}
local refresh = line.refresh
line.refresh = function(opts)
	if opts and opts.place and not opts.trigger then
		table.insert(ticks, vim.uv.hrtime() / 1e6)
	end
	return refresh(opts)
end
local function foreground(expected)
	local result = vim.api.nvim_eval_statusline(vim.o.statusline, { highlights = true })
	local found = {}
	for _, hl in ipairs(result.highlights) do
		local fg = vim.api.nvim_get_hl(0, { name = hl.group, link = false }).fg
		if fg then
			found[fg] = true
		end
	end
	assert(found[expected] and found[0xabcdef], vim.inspect(result))
end
local function check(delay, fn)
	vim.defer_fn(function()
		local ok, err = pcall(fn)
		if not ok then
			print(err)
			vim.cmd("cquit")
		end
	end, delay)
end
local function status()
	return vim.api.nvim_eval_statusline(vim.o.statusline, {}).str
end
check(30, function()
	vim.api.nvim_input("ia")
end)
check(170, function()
	foreground(0x112233)
	vim.api.nvim_input("é界🙂x")
end)
check(340, function()
	local line_text = status()
	assert(wpm.stats().characters == 5, wpm.stats().characters)
	assert(line_text:find("120 WPM"), line_text)
	foreground(0x445566)
	assert(line_text:find("120 WPM avg 120 best 120"), line_text)
	assert(#ticks >= 6, #ticks)
	local interval = (ticks[#ticks] - ticks[1]) / (#ticks - 1)
	assert(interval > 15 and interval < 45, interval)
	print("live", wpm.get(), interval)
	vim.api.nvim_paste("paste", false, -1)
	vim.api.nvim_input("<Esc>@q")
end)
vim.fn.setreg("q", "iabc\027")
check(850, function()
	assert(wpm.stats().characters == 5, wpm.stats().characters)
	assert(not status():find("WPM"))
	assert(vim.json.decode(vim.fn.readfile(vim.fn.stdpath("state") .. "/wpm.jsonl")[1]).characters == 5)
	assert(wpm.stats().best == 120 and wpm.stats().average < 120)
	vim.api.nvim_input("iz")
end)
check(950, function()
	assert(wpm.stats().characters == 6)
	wpm.setup()
	vim.api.nvim_input("y")
end)
check(1050, function()
	assert(wpm.stats().characters == 1)
	wpm.setup({ window_ms = 100, update_ms = 1000, sparkline = true, hide_idle = false })
	vim.api.nvim_input("a")
end)
check(1120, function()
	assert(wpm.get() == "█ 120 WPM", wpm.get())
end)
check(1250, function()
	assert(wpm.get() == "0 WPM", wpm.get())
	vim.api.nvim_input("b")
end)
check(1310, function()
	assert(wpm.get() == "120 WPM", wpm.get())
	wpm.teardown()
	ticks = {}
end)
check(2250, function()
	assert(#ticks == 0, #ticks)
	wpm.setup({ hide_idle = false, icon = "⚡", format = { "{speed}%#Error#" } })
	line.refresh({ force = true })
	assert(status():find("⚡ 0%#Error#", 1, true), status())
	wpm.teardown()
	vim.fn.delete(vim.fn.stdpath("state") .. "/wpm.jsonl")
	print("idle passed")
	vim.cmd("qa!")
end)
