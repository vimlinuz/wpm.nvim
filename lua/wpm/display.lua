local defaults = { "{sparkline}", "{speed} {unit}", "avg {average}", "best {best}" }
local fields = { sparkline = true, speed = true, unit = true, average = true, best = true }

return function(opts)
	local layout = opts.format
	if layout == nil then
		layout = defaults
	end
	assert(type(layout) == "table" and vim.islist(layout), "format must be a list of strings")
	for _, template in ipairs(layout) do
		assert(type(template) == "string", "expected a format string")
		for key in template:gmatch("{(%w+)}") do
			assert(fields[key], "unknown display field: " .. key)
		end
	end
	local icon, separator = opts.icon, opts.separator
	if separator == nil then
		separator = " "
	end
	assert(icon == nil or type(icon) == "string", "icon must be a string")
	assert(type(separator) == "string", "separator must be a string")
	local factor = opts.unit == "cpm" and 5 or 1
	return function(stats, history)
		if opts.hide_idle and stats.idle then
			return ""
		end
		local values = {
			speed = string.format("%.0f", stats[opts.unit]),
			unit = opts.unit:upper(),
			average = opts.average and string.format("%.0f", stats.average * factor),
			best = opts.best and string.format("%.0f", stats.best * factor),
			sparkline = opts.sparkline and not stats.idle and #history > 0 and table.concat(history),
		}
		local parts = {}
		for _, template in ipairs(layout) do
			local visible = true
			local part = template:gsub("{(%w+)}", function(key)
				if not values[key] then
					visible = false
				end
				return values[key]
			end)
			if visible and part ~= "" then
				table.insert(parts, part)
			end
		end
		local text = table.concat(parts, separator)
		if text ~= "" and icon and icon ~= "" then
			return icon .. " " .. text
		end
		return text
	end
end
