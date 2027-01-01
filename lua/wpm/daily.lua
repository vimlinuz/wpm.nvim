-- Append one aggregate per day per burst, allowing concurrent editors.
return function()
	local pending = {}
	return function(count, wpm)
		if count then
			local date = os.date("%Y-%m-%d")
			local day = pending[date] or { date = date, characters = 0, best_wpm = 0 }
			day.characters = day.characters + count
			day.best_wpm = math.max(day.best_wpm, wpm)
			pending[date] = day
		elseif next(pending) then
			local lines = {}
			for _, day in pairs(pending) do
				table.insert(lines, vim.json.encode(day))
			end
			local path = vim.fn.stdpath("state") .. "/wpm.jsonl"
			local ok, result = pcall(vim.fn.writefile, lines, path, "a")
			if not ok or result ~= 0 then
				vim.notify_once("wpm: could not save daily stats", vim.log.levels.WARN)
			else
				pending = {}
			end
		end
	end
end
