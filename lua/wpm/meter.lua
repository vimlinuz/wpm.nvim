-- Keep only monotonic timestamps in the rolling window.
return function(window)
	local times, first, last = {}, 1, 0
	local total, best, start = 0, 0, nil
	return function(now, count)
		while first <= last and times[first] <= now - window do
			times[first] = nil
			first = first + 1
		end
		if first > last then
			first, last = 1, 0
		end
		if count then
			start = start or now
			total = total + count
			for _ = 1, count do
				last = last + 1
				times[last] = now
			end
		end
		local cpm = (last - first + 1) * 60000 / window
		best = math.max(best, cpm / 5)
		return {
			wpm = cpm / 5,
			cpm = cpm,
			best = best,
			average = total * 12000 / math.max(window, now - (start or now)),
			characters = total,
			idle = last == 0,
		}
	end
end
