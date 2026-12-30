--!nocheck
-- legend (issue 5218, switch spaRarer): spas that build Spa Level 2. The player's chance tier moves to the level's table
-- at once, the next customer to join brings the scripted Legendary, one time, with its notice; helpers leave it alone;
-- its mark goes when it is paid for. A spa already at Level 2 that never washed a Legendary gets one as it joins; one
-- that did gets none; a spa at Level 1 gets none.
local Play = {
	issue = 5218,
	about = "Spa Level 2 brings a Legendary cat once, and rarer cats from then on",
	seconds = 12,
	selftest = {
		{ off = { "spaRarer" }, want = { "no Legendary came after Spa Level 2" } },
	},
}

function Play.run()
	local Rules, CatRules = shared("SpaRarerRules"), shared("CatRules")
	local function cats(bot)
		return bot:attr(Rules.ATTRIBUTE)
	end
	-- takes the cat at `place` to the tub and washes it
	local function serve(bot, place)
		bot.cat, bot.paid = nil, nil
		for _ = 1, 60 do
			if bot:carry() == CarryRules.ARMS then
				break
			end
			bot:up("RequestCat")
			bot:nearCounter(place)
			bot:up("RequestTakeCat", place)
			task.wait(1)
		end
		for _ = 1, 20 do
			if bot.cat then
				break
			end
			bot:nearTub()
			bot:up("RequestPlaceCat")
			task.wait(1)
		end
		if bot.cat == nil then
			fail("no cat went into the tub", bot.name)
			return nil
		end
		local kind = bot.cat.kind
		task.wait(16)
		bot:report("ReportScrubbed")
		for _ = 1, 30 do
			bot:report("ReportBrushStroke")
		end
		bot:report("RequestPickBow", SpaRules.BOWS[1])
		for _ = 1, 40 do
			bot:report("RequestPhoto")
			task.wait(1)
			if bot.paid then
				return kind
			end
		end
		fail("a finished wash never paid", bot.name, kind)
		return kind
	end
	local function told(bot)
		local n = 0
		for _, text in bot.notices do
			if text == Rules.LEGEND_NOTICE then
				n += 1
			end
		end
		return n
	end
	-- whether a Legendary rolled before still waits in the line: it is the scripted one then, with the mark and no notice
	local function inLine(bot)
		for _, each in services.SpaService.lineForWorkers(bot.player) do
			if CatRules.rarityOf(each.kind) == Rules.RARITY then
				return true
			end
		end
		return false
	end
	-- until the Legendary walked in: the first cat is asked for, so the line fills, then each wash frees a place
	local function waitFor(bot, rolled)
		bot:up("RequestCat")
		task.wait(8)
		for _ = 1, 6 do
			if told(bot) > 0 or (rolled and cats(bot) ~= nil) then
				return true
			end
			serve(bot, 1) -- a free place in the line
			task.wait(6)
		end
		return told(bot) > 0 or (rolled and cats(bot) ~= nil)
	end

	for index = 1, 4 do
		saved(700 + index, {
			stars = 5,
			coins = 5000,
			stations = { SecondTub = true, Counter1 = true, WaitSeats1 = true },
			index = { Starcoat = { washed = true, resident = false } },
		})
		local bot = join("Level" .. index, 700 + index)
		local before = bot:attr(CatRules.TIER_ATTRIBUTE)
		if cats(bot) ~= nil then
			fail("a spa at Level 1 is given the Legendary", bot.name)
		end
		bot:up("RequestCat") -- the line is full before the level is built
		task.wait(8)
		bot:up("RequestBuild", "SpaTier2")
		task.wait(2)
		if bot:save().stations.SpaTier2 ~= true then
			fail("Spa Level 2 was not built", bot.name)
			continue
		end
		local after = bot:attr(CatRules.TIER_ATTRIBUTE)
		if isOn(Rules.FLAG) then
			if CatRules.chancesAt(after).Legendary <= CatRules.chancesAt(before).Legendary then
				fail("the shown chances did not move with the level", before, after)
			end
		end
		task.wait(Rules.AFTER_SECONDS + 1)
		local rolled = inLine(bot)
		if not waitFor(bot, rolled) then
			fail("no Legendary came after Spa Level 2", bot.name)
			continue
		end
		count("Legendary cats")
		if CatRules.rarityOf(cats(bot)) ~= "Legendary" then
			fail("the scripted cat is no Legendary", cats(bot))
		end
		if told(bot) ~= (if rolled then 0 else 1) then
			fail("its notice came another number of times than once", told(bot))
		end
		local place, entry = nil, nil
		for at, each in services.SpaService.lineForWorkers(bot.player) do
			if each.kind == cats(bot) then
				place, entry = at, each
			end
		end
		if entry == nil then
			fail("the Legendary is not in the line", bot.name)
			continue
		end
		if entry.reserved ~= true then
			fail("a helper may take the Legendary", bot.name)
		end
		if not rolled and entry.dirt ~= Rules.DIRT then
			fail("the Legendary has another dirt level", entry.dirt)
		end
		-- wash the line until it is served
		for _ = 1, 8 do
			if cats(bot) == nil then
				break
			end
			serve(bot, 1)
		end
		if cats(bot) ~= nil then
			fail("the mark stays after the pay", bot.name)
		else
			count("washed")
		end
		serve(bot, 1)
		task.wait(8)
		if told(bot) ~= (if rolled then 0 else 1) then
			fail("a second Legendary was scripted", bot.name)
		end
		bot:leave()
		task.wait(3)
	end

	saved(720, { stars = 5, stations = { SecondTub = true, SpaTier2 = true } })
	local there = join("There", 720)
	if isOn(Rules.FLAG) and not waitFor(there) then
		fail("a spa at Level 2 with no Legendary washed gets none", there.name)
	end
	saved(721, {
		stars = 5,
		stations = { SecondTub = true, SpaTier2 = true },
		index = { Starcoat = { washed = true, resident = false } },
	})
	local had = join("Had", 721)
	serve(had, 1)
	task.wait(8)
	if told(had) ~= 0 then
		fail("a spa that washed a Legendary is given one again", had.name)
	end
	atLeast("Legendary cats", 4)
	atLeast("washed", 3)
end

return Play
