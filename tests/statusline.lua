local wpm = require("wpm")
local kind = vim.env.WPM_TEST
vim.o.termguicolors = true
vim.o.laststatus = 3
wpm.setup({
	window_ms = 500,
	update_ms = 25,
	average = true,
	best = true,
	colors = { [0] = "#112233", [120] = "#445566" },
})
if kind == "heirline" then
	require("heirline").setup({ statusline = { { provider = "left%=" }, wpm.heirline() } })
elseif kind == "mini" then
	local mini = require("mini.statusline")
	mini.setup({
		content = {
			active = function()
				return mini.combine_groups({ "left", "%=", wpm.statusline() })
			end,
		},
	})
else
	assert(kind == "native")
	vim.o.statusline = [[left%=%{%v:lua.require('wpm').statusline()%}]]
end
local function check(ms, fn)
	vim.defer_fn(function()
		local ok, err = pcall(fn)
		if not ok then
			print(kind, err)
			vim.cmd("cquit")
		end
	end, ms)
end
local function expect(text, fg)
	local result = vim.api.nvim_eval_statusline(vim.o.statusline, { highlights = true, maxwidth = 100 })
	assert(result.str:find("left") and vim.endswith(result.str, text), vim.inspect(result))
	assert(wpm.provider() == text)
	if not fg then
		assert(not result.str:find("WPM") and wpm.statusline() == "")
		return
	end
	for _, h in ipairs(result.highlights) do
		if vim.api.nvim_get_hl(0, { name = h.group, link = false }).fg == fg then
			return
		end
	end
	error(vim.inspect(result))
end
check(30, function()
	expect("")
	vim.api.nvim_input("ia")
end)
check(160, function()
	expect("24 WPM avg 24 best 24", 0x112233)
	vim.cmd("colorscheme default")
	vim.api.nvim_input("bcde")
end)
check(320, function()
	expect("120 WPM avg 120 best 120", 0x445566)
end)
check(850, function()
	expect("")
	assert(wpm.stats().best == 120)
	wpm.setup({ hide_idle = false, colors = false })
	assert(wpm.statusline() == "0 WPM")
	assert(not pcall(wpm.setup, { format = { "{unknown}" } }))
	assert(wpm.get() == "0 WPM")
	wpm.setup({ hide_idle = false, unit = "cpm", average = true, separator = "%", format = { "{unit}", "μ{average}" } })
	assert(wpm.provider() == "CPM%μ0" and wpm.statusline() == "CPM%%μ0")
	wpm.setup({
		hide_idle = false,
		icon = "⚡",
		separator = " · ",
		format = { "{sparkline}", "↑{best}", "{average}", "{speed}%#Error#" },
		best = true,
		colors = true,
	})
	expect("⚡ ↑0 · 0%#Error#", 0xe06c75)
	wpm.setup({ hide_idle = false, icon = "⚡", format = { "{average}" } })
	expect("")
	wpm.teardown()
	assert(wpm.statusline() == "")
	print(kind, "passed")
	vim.cmd("qa!")
end)
