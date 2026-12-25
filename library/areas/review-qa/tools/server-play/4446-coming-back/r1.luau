-- time zones and days: one bot per zone comes back at many times; each day's gift, quests and play gifts against own sums
boot()
local H, D = 3600, 86400
local start = 1798221600 - 18 * H -- Dec 25 00:00 UTC
local bad = 0
local function check(ok, ...) if not ok then bad += 1 print("DIFF", ...) end end
local CR, PG, QR = S("CheckinRules"), S("PlayGiftRules"), S("QuestRules")
local random = Random.new(mode.seed or 1)
local id = 100
local zones = { -12, -11, -8, -5, -3, 0, 1, 5, 9, 13, 14 }
local t = 0
for _, tz in zones do
	id += 1
	local at = start + random:NextInteger(0, D - 1)
	local lastClaim, claims, weekDay, drawn, drawDay = nil, 0, 0, nil, nil
	local s0 = rich({}) s0.quests.tz = nil s0.playSeconds = 40000 s0.pets = {} s0.workers = {} s0.createdAt = at - 5 * D s0.lastSeen = at - 3 * H
	s0.checkin = { days = 0, lastDay = 0 }
	all.DataService.stored[id] = s0
	for visit = 1, (mode.visits or 14) do
		UIShim.setDate(at)
		local b = join("Z" .. tz, id)
		task.wait(2)
		b:up("ReportTimeZone", tz)
		task.wait(6)
		local s = b:save()
		check(s ~= nil and s.quests.tz == tz, tz, "tz", s and s.quests.tz)
		local today = (os.time() + tz * H) // D
		local want = if lastClaim == today then nil else claims % 7 + 1
		check(b:attr("CheckinReady") == want, tz, visit, os.date("!%c", os.time()), "ready", b:attr("CheckinReady"), "want", want)
		b:up("RequestCheckin") task.wait(0.5)
		if want then claims += 1 lastClaim = today end
		check(s.checkin.days == (claims == 0 and 0 or (claims - 1) % 7 + 1), tz, visit, "days", s.checkin.days, claims)
		b:up("RequestCheckin") task.wait(0.5)
		check(s.checkin.days == (claims == 0 and 0 or (claims - 1) % 7 + 1), tz, visit, "second claim", s.checkin.days, claims)
		check(s.quests.day == today, tz, visit, "quest day", s.quests.day, today)
		check(#s.quests.daily == 5, tz, "quests", #s.quests.daily)
		if drawDay == today then check(table.concat(s.quests.daily, ",") == drawn, tz, visit, "quests redrawn") end
		drawDay, drawn = today, table.concat(s.quests.daily, ",")
		check(s.playGifts and s.playGifts.day == today, tz, visit, "play gift day", s.playGifts and s.playGifts.day, today)
		-- cross the player's midnight while in game
		local midnight = (today + 1) * D - tz * H
		if random:NextNumber() < 0.4 then
			UIShim.setDate(midnight - 5) task.wait(3)
			check(b:attr("CheckinReady") == nil, tz, visit, "ready before midnight", b:attr("CheckinReady"))
			task.wait(9)
			check(b:attr("CheckinReady") == claims % 7 + 1, tz, visit, "after midnight", b:attr("CheckinReady"), claims % 7 + 1)
			check(b:attr("PlayGiftGot") == 0, tz, visit, "gifts after midnight", b:attr("PlayGiftGot"))
			task.wait(62)
			check(s.quests.day == today + 1, tz, visit, "quests after midnight", s.quests.day - today)
			drawDay = today + 1 drawn = table.concat(s.quests.daily, ",")
			at = os.time()
		end
		b:leave()
		task.wait(1)
		at = os.time() + ({ 120, 600, 5 * H, 11 * H, D, D + 3 * H, 3 * D, 9 * D })[random:NextInteger(1, 8)]
		t += 1
	end
end
say("DONE visits", t, "bad", bad)
