local component = require("lualine.component"):extend()
local wpm = require("wpm")

function component:init(options)
	wpm.ensure()
	options.color = options.color or function()
		return wpm.color() or {}
	end
	component.super.init(self, options)
end

function component.update_status()
	return (wpm.get():gsub("%%", "%%%%"))
end

return component
