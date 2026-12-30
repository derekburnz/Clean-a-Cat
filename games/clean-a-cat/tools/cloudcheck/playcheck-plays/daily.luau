--!nocheck
-- daily (issue 4739): every day of the Daily card pays what the card and the leaving screen promised for it, once. Each
-- day is a save already in the middle of a card, so a card begun on the older list goes on at its day too.
local Play = {
	issue = 4739,
	about = "each Daily gift pays what its card and the leaving screen say, once, and a new player's next day the Epic pet",
	seconds = 2,
}

function Play.run()
	local CheckinRules, CheckinViewRules = shared("CheckinRules"), shared("CheckinViewRules")
	local LeaveSellRules, LeaveLoudRules = shared("LeaveSellRules"), shared("LeaveLoudRules")
	local best = isOn(CheckinRules.BEST_FLAG)
	if not (isOn(CheckinRules.FLAG) and best and isOn(CheckinRules.RICH_FLAG)) then
		fail("the switches of the richer Daily list are off")
		return
	end
	-- written out here on purpose: a change of the list must be made in both places
	local WANT = {
		{ crate = "good", crates = 1 },
		{ pet = "Dragon", rarity = "Epic" },
		{ crate = "good", crates = 2 },
		{ crate = "star", crates = 2 },
		{ crate = "good", crates = 3 },
		{ crate = "star", crates = 3 },
		{ pet = "King", rarity = "Legendary", coins = 2000 },
	}
	local function expect(ok, what, ...)
		count("checks")
		if not ok then
			fail(what, ...)
		end
	end
	local function held(save)
		local out = { coins = save.coins, pets = #save.pets, crates = {} }
		for _, kind in CrateRules.KINDS do
			out.crates[kind] = save.crates[kind] or 0
		end
		return out
	end
	for day, want in WANT do
		-- day 1 waits on a new save's first day; every later day on a card already begun
		saved(500 + day, {
			createdAt = if day == 1 then os.time() else os.time() - 5 * 86400,
			checkin = { days = day - 1, lastDay = if day == 1 then 0 else 1, weeks = 0, lucky = 0 },
		})
		local bot = join(`Daily{day}`, 500 + day)
		task.wait(6) -- CheckinService looks every 5 s
		local ready, days = bot:attr(CheckinRules.READY_ATTRIBUTE), bot:attr(CheckinRules.DAYS_ATTRIBUTE)
		expect(ready == day, `day {day}: waits on a card with {day - 1} days taken`, ready, days)
		local tile = CheckinViewRules.tiles(ready, days or 0, true, 1, best)[day]
		local hook = LeaveSellRules.reward({ checkin = true, ready = ready, days = days or 0, best = best, windowCats = 0 }, isOn)
		expect(hook ~= nil and hook.icon == tile.icon, `day {day}: the leaving screen shows the card's picture`)
		-- (leaveLoud, issue 4740) the next day's gift, promised while today's waits and again once it is taken
		local nextDay = day % #WANT + 1
		local promise = CheckinViewRules.tiles(nil, 0, true, 1, best)[nextDay]
		local function promised(when)
			local loud = LeaveLoudRules.tomorrow({
				checkin = true,
				ready = bot:attr(CheckinRules.READY_ATTRIBUTE),
				days = bot:attr(CheckinRules.DAYS_ATTRIBUTE) or 0,
				best = best,
				windowCats = 0,
			}, isOn)
			local rarity = WANT[nextDay].rarity
			expect(
				loud ~= nil
					and loud.icon == promise.icon
					and (rarity == nil or string.find(loud.big, string.upper(rarity), 1, true) ~= nil),
				`day {day}: the loud leaving screen promises day {nextDay} {when}`,
				loud and loud.big
			)
			return loud
		end
		local waits = promised("before the claim")
		-- (dayTwoSure, issue 5297) only a new save's next day is sure without today's claim
		local sure = day == 1 and isOn(CheckinRules.SURE_FLAG)
		expect(
			waits ~= nil and (waits.heading == "TOMORROW") == sure,
			`day {day}: it says tomorrow while today's waits only when that is sure`,
			waits and waits.heading
		)
		local before = held(bot:save())
		-- (dailyCards, issue 4749) the card's time left ends the second the server's own day count turns
		if isOn(CheckinRules.CARDS_FLAG) then
			local SaveSchema = shared("SaveSchema")
			local at, now, save = bot:attr(CheckinRules.NEXT_ATTRIBUTE), os.time(), bot:save()
			expect(
				type(at) == "number"
					and SaveSchema.day(save, at - 1) == SaveSchema.day(save, now)
					and SaveSchema.day(save, at) == SaveSchema.day(save, now) + 1,
				`day {day}: the next gift's time`,
				at,
				now
			)
		end
		bot:up("RequestCheckin")
		task.wait(1)
		local save = bot:save()
		local after = held(save)
		for _, kind in CrateRules.KINDS do
			local more = if kind == want.crate then want.crates else 0
			local got = after.crates[kind] - before.crates[kind]
			expect(got == more, `day {day}: {kind} crates`, got, more)
		end
		expect(tile.crate == want.crate, `day {day}: the card shows its crate`, tile.crate)
		expect(after.coins - before.coins == (want.coins or 0), `day {day}: the coins`, after.coins - before.coins)
		expect(after.pets - before.pets == (if want.pet then 1 else 0), `day {day}: the pets`, after.pets - before.pets)
		if want.pet then
			local pet = save.pets[#save.pets]
			expect(pet ~= nil and pet.kind == want.pet and pet.star == 1, `day {day}: the pet`, pet and pet.kind)
			expect(CrateRules.rarityOf(want.pet) == want.rarity, `day {day}: its rarity`)
			expect(pet ~= nil and pet.slot == CrateRules.PLAYER_SLOT, `day {day}: it walks beside a player with a free slot`)
			expect(string.find(tile.icon, want.pet, 1, true) ~= nil, `day {day}: the card shows the pet`, tile.icon)
		end
		local taken = promised("after the claim")
		expect(taken ~= nil and taken.heading == "TOMORROW", `day {day}: it says tomorrow once today's is taken`)
		bot:up("RequestCheckin")
		task.wait(1.5)
		bot:up("RequestCheckin")
		task.wait(1)
		local again = held(bot:save())
		expect(again.coins == after.coins and again.pets == after.pets, `day {day}: a second claim pays nothing`)
		for _, kind in CrateRules.KINDS do
			expect(again.crates[kind] == after.crates[kind], `day {day}: a second claim gives no {kind} crate`)
		end
		bot:leave()
		task.wait(2)
	end
	-- (dayTwoSure, issue 5297) a new player is promised the Epic pet, leaves, and is back the next day: one claim gives
	-- it, day 1 claimed before or not. The night is the save set one day back, with the calendar's own time zone.
	local ReturnGiftRules = shared("ReturnGiftRules")
	local BurstRules = shared("RewardBurstRules")
	for index, case in { { tz = 0 }, { tz = -8 }, { tz = 13 }, { tz = -5, claims = true } } do
		local id = 520 + index
		local who = `next day {index}`
		saved(id, { createdAt = os.time(), playSeconds = 0, visits = 0, checkin = { days = 0, lastDay = 0, weeks = 0, lucky = 0 } })
		local bot = join(`Next{index}`, id)
		bot:save().quests.tz = case.tz
		task.wait(6)
		if case.claims then
			bot:up("RequestCheckin")
			task.wait(1)
		end
		local ready, days = bot:attr(CheckinRules.READY_ATTRIBUTE), bot:attr(CheckinRules.DAYS_ATTRIBUTE)
		local loud = LeaveLoudRules.tomorrow({ checkin = true, ready = ready, days = days, best = best, windowCats = 0 }, isOn)
		expect(loud ~= nil and loud.heading == "TOMORROW" and loud.icon == "PetWhole_Dragon", `{who}: the leaving screen promises the pet`)
		local card = ReturnGiftRules.cardPics(isOn, ready, days, 1)[2]
		expect(card ~= nil and card.icon == "PetWhole_Dragon", `{who}: the Tomorrow card promises the pet`)
		local later = table.clone(bot:save())
		later.createdAt -= 86400
		later.checkin = table.clone(later.checkin)
		if later.checkin.lastDay > 0 then
			later.checkin.lastDay -= 1
		end
		bot:leave()
		task.wait(2)
		saved(id + 10, later)
		local back = join(`Back{index}`, id + 10)
		task.wait(6)
		expect(back:attr(CheckinRules.READY_ATTRIBUTE) == 2, `{who}: day 2 waits`, back:attr(CheckinRules.READY_ATTRIBUTE))
		local before = held(back:save())
		for _ = 1, 3 do
			back:up("RequestCheckin")
			task.wait(1.5)
		end
		local after = held(back:save())
		local crates = after.crates.good - before.crates.good
		expect(crates == (if case.claims then 0 else 1), `{who}: day 1's crate, once`, crates)
		expect(after.pets - before.pets == 1, `{who}: one pet`, after.pets - before.pets)
		local pet = back:save().pets[after.pets]
		expect(pet ~= nil and pet.kind == "Dragon", `{who}: the Epic pet`, pet and pet.kind)
		expect(back:save().checkin.days == 2, `{who}: day 2 is taken`)
		-- one notice, the pet's big pop-up: a crate named in it would make it a small note (crateNotes, issue 5137)
		local pops = {}
		for _, text in back.notices do
			if string.find(text, "Dragon", 1, true) then
				table.insert(pops, text)
			end
		end
		local said = pops[1] or ""
		expect(#pops == 1 and BurstRules.isClaim(said, "info", math.huge), `{who}: one claim pop-up`, #pops, said)
		expect(string.find(string.lower(said), "crate", 1, true) == nil, `{who}: the pet's pop-up names no crate`, said)
		back:leave()
		task.wait(2)
	end
	atLeast("checks", 7 * 19 + 4 * 9)
end

return Play
