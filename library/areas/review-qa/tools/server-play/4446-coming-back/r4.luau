-- the come back tomorrow crate: first join at each hour of an evening, back the next day, per time zone
boot()
local H, D = 3600, 86400
local start = 1798221600 - 18 * H -- Dec 25 00:00 UTC
local id = 700
local bad, n = 0, 0
for _, tz in { -8, -5, 0, 1, 9 } do
	local line = {}
	for _, hour in { 1, 8, 15, 18, 20, 22 } do -- the player's own clock, first join
		for _, back in { 10, 17 } do -- next day at this hour
			id += 1 n += 1
			local first = start + D + hour * H - tz * H
			UIShim.setDate(first)
			local b = join("T" .. id, id) task.wait(3) b:up("ReportTimeZone", tz) task.wait(1)
			local k0 = b:save().crates.normal or 0
			b:leave() task.wait(1)
			-- same evening, 20 minutes later
			UIShim.setDate(first + 1200)
			b = join("T" .. id, id) task.wait(2)
			local same = b:save().returnGift == true
			b:leave() task.wait(1)
			UIShim.setDate(start + 2 * D + back * H - tz * H)
			b = join("T" .. id, id) task.wait(2)
			local nxt = b:save().returnGift == true
			b:leave() task.wait(0.5)
			if not nxt or same then bad += 1 table.insert(line, string.format("%d:00>%s", hour, if same then "same evening" else "next day " .. back .. ":00 NONE")) end
		end
	end
	print("INFO tz", tz, table.concat(line, "; "))
end
say("DONE cases", n, "wrong", bad)
