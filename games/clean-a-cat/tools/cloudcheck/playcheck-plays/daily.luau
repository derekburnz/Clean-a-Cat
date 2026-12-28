--!nocheck
-- daily (issue 4739): every day of the Daily card pays what the card and the leaving screen promised for it, once. Each
-- day is a save already in the middle of a card, so a card begun on the older list goes on at its day too.
local Play = {
	issue = 4739,
	about = "each Daily gift pays what its card and the leaving screen say, once",
	seconds = 13,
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
		saved(500 + day, { checkin = { days = day - 1, lastDay = 1, weeks = 0, lucky = 0 } })
		local bot = join(`Daily{day}`, 500 + day)
		task.wait(6) -- CheckinService looks every 5 s
		local ready, days =
			bot:attr(CheckinRules.READY_ATTRIBUTE), bot:attr(CheckinRules.DAYS_ATTRIBUTE)
		expect(ready == day, `day {day}: waits on a card with {day - 1} days taken`, ready, days)
		local tile = CheckinViewRules.tiles(ready, days or 0, true, 1, best)[day]
		local hook = LeaveSellRules.reward(
			{ checkin = true, ready = ready, days = days or 0, best = best, windowCats = 0 },
			isOn
		)
		expect(
			hook ~= nil and hook.icon == tile.icon,
			`day {day}: the leaving screen shows the card's picture`
		)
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
					and (
						rarity == nil
						or string.find(loud.big, string.upper(rarity), 1, true) ~= nil
					),
				`day {day}: the loud leaving screen promises day {nextDay} {when}`,
				loud and loud.big
			)
			return loud
		end
		local waits = promised("before the claim")
		expect(
			waits ~= nil and waits.heading ~= "TOMORROW",
			`day {day}: it does not say tomorrow while today's waits`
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
		expect(
			after.coins - before.coins == (want.coins or 0),
			`day {day}: the coins`,
			after.coins - before.coins
		)
		expect(
			after.pets - before.pets == (if want.pet then 1 else 0),
			`day {day}: the pets`,
			after.pets - before.pets
		)
		if want.pet then
			local pet = save.pets[#save.pets]
			expect(
				pet ~= nil and pet.kind == want.pet and pet.star == 1,
				`day {day}: the pet`,
				pet and pet.kind
			)
			expect(CrateRules.rarityOf(want.pet) == want.rarity, `day {day}: its rarity`)
			expect(
				pet ~= nil and pet.slot == CrateRules.PLAYER_SLOT,
				`day {day}: it walks beside a player with a free slot`
			)
			expect(
				string.find(tile.icon, want.pet, 1, true) ~= nil,
				`day {day}: the card shows the pet`,
				tile.icon
			)
		end
		local taken = promised("after the claim")
		expect(
			taken ~= nil and taken.heading == "TOMORROW",
			`day {day}: it says tomorrow once today's is taken`
		)
		bot:up("RequestCheckin")
		task.wait(1.5)
		bot:up("RequestCheckin")
		task.wait(1)
		local again = held(bot:save())
		expect(
			again.coins == after.coins and again.pets == after.pets,
			`day {day}: a second claim pays nothing`
		)
		for _, kind in CrateRules.KINDS do
			expect(
				again.crates[kind] == after.crates[kind],
				`day {day}: a second claim gives no {kind} crate`
			)
		end
		bot:leave()
		task.wait(2)
	end
	atLeast("checks", 7 * 19)
end

return Play
