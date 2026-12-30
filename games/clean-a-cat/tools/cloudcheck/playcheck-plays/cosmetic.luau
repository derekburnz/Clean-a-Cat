--!nocheck
-- cosmetic (issue 4743, switch cosmeticCrates): Cosmetic Crates opened one at a time until every look is won. No look
-- comes twice, only a finished rarity pays, a Legendary comes at the 20th crate at the latest, the card's own list held
-- the prize, a look can be worn at once, and all of it is there after a rejoin. Then each place in play that gives one:
-- the two Main Quests, the daily and weekly quests, the Daily card, the 20 minute play gift, a town gift and the
-- trophies, each its number of crates once, and none with the switch off.
-- (oneLookCrate, issue 5171) The crate holds the decor pieces too: each one won stands in the spa, none comes twice, and
-- the Market sells the crate at its price until every Legendary is owned, never a Decor Crate.
local Play = {
	issue = 4743,
	about = "Cosmetic Crates opened until every look is won",
	seconds = 2,
}

-- Every other source, played by a new player each: `on` is the switch.
local function sources(on)
	local Rules, SaveSchema = shared("CosmeticCrateRules"), shared("SaveSchema")
	RS:SetAttribute(`LiveFlag_{Rules.FLAG}`, on)
	local who = if on then 920 else 960
	local function player(changes)
		who += 1
		saved(who, changes)
		return join(`Src{who}`, who)
	end
	local function held(bot)
		return Rules.clean(bot:save().cosmeticCrates)
	end
	-- `act` must bring `want` crates with the switch on and none with it off
	local function brings(what, bot, want, act)
		local before = held(bot)
		act()
		local got = held(bot) - before
		if got ~= (if on then want else 0) then
			fail(
				"a source gave the wrong number of crates",
				what,
				if on then "on" else "off",
				got,
				want
			)
		elseif want > 0 then
			count(if on then "source crates" else "sources off")
		end
	end

	-- quests: one at the day's third done, two once the whole week's are
	local QuestRules = shared("QuestRules")
	local bot = player({})
	task.wait(1)
	services.SpaService.washed:Fire(bot.player, {}) -- draws today's quests
	local book = bot:save().quests
	local function finish(id)
		local q = QuestRules.get(id)
		services.SpaService.washed:Fire(bot.player, { [q.counts] = q.goal })
		task.wait(0.1)
	end
	local function doneToday()
		local n = 0
		for _, id in book.daily do
			n += if book.claimed[id] then 1 else 0
		end
		return n
	end
	local week = {}
	for _, q in QuestRules.weekly(isOn) do
		table.insert(week, q.id)
	end
	if #book.daily < Rules.DAILY_AT or #week == 0 then
		fail("no quests to finish", #book.daily, #week)
	end
	for _, list in { book.daily, week } do
		for _, id in table.clone(list) do
			local before, had, days, weekly =
				held(bot), book.claimed[id], doneToday(), book.weeklyCrate
			finish(id)
			local want = 0
			if days < Rules.DAILY_AT and doneToday() >= Rules.DAILY_AT then
				want += Rules.DAILY
				count(if on then "source crates" else "sources off")
			end
			if book.weeklyCrate and not weekly then
				want += Rules.WEEKLY
				count(if on then "source crates" else "sources off")
			end
			if not had and not book.claimed[id] then
				fail("a quest did not finish", id)
			end
			if held(bot) - before ~= (if on then want else 0) then
				fail("a quest gave the wrong number of crates", id, held(bot) - before, want)
			end
		end
	end
	brings("quests already done", bot, 0, function()
		for _, id in table.clone(book.daily) do
			finish(id)
		end
	end)
	bot:leave()

	-- the Daily card: days 6 and 7, one each
	local CheckinRules = shared("CheckinRules")
	for day = 5, 7 do
		bot = player({ checkin = { days = day - 1, lastDay = 1, weeks = 0, lucky = 0 } })
		task.wait(6) -- CheckinService looks every 5 s
		if bot:attr(CheckinRules.READY_ATTRIBUTE) ~= day then
			fail("the Daily gift does not wait", day, bot:attr(CheckinRules.READY_ATTRIBUTE))
		end
		brings(
			`Daily day {day}`,
			bot,
			if table.find(Rules.CHECKIN_DAYS, day) then 1 else 0,
			function()
				bot:up("RequestCheckin")
				task.wait(1)
				bot:up("RequestCheckin") -- a second tap pays nothing
			end
		)
		bot:leave()
	end

	-- the play gift at 20 minutes: not a moment before, and once
	local PlayGiftRules = shared("PlayGiftRules")
	local at = Rules.PLAY_MINUTES * 60
	bot = player({})
	for index, step in PlayGiftRules.steps() do
		if step.at == at then
			local save = bot:save()
			save.playGifts =
				{ day = SaveSchema.day(save, os.time()), seconds = at - 8, got = index - 1 }
		end
	end
	brings("the play gift too soon", bot, 0, function()
		bot:up(PlayGiftRules.REMOTE)
	end)
	task.wait(14)
	brings("the play gift", bot, Rules.PLAY, function()
		bot:up(PlayGiftRules.REMOTE)
		task.wait(1.5)
		bot:up(PlayGiftRules.REMOTE)
	end)
	bot:leave()

	-- town gifts: only the ones that say so, about one in ten
	local TownGiftRules = shared("TownGiftRules")
	bot = player({ townGifts = { day = 0, count = 0 } })
	local said
	bot.onEvent = function(event, x)
		if event == TownGiftRules.REMOTE then
			said = x[1]
		end
	end
	local boxes = if on then 400 else 60
	local crates = 0
	for _ = 1, boxes do
		said = nil
		bot:save().cosmeticCrates = 0
		if not services.TownGiftService.openFor(bot.player, Vector3.zero) then
			fail("a town gift did not open", TownGiftRules.FLAG)
			break
		end
		task.wait(0.1)
		local got = held(bot)
		if got ~= (if said == "cosmeticCrate" then 1 else 0) then
			fail("a town gift gave another thing than it said", said, got)
		end
		crates += got
	end
	local share = crates / boxes * 100
	if on and math.abs(share - Rules.TOWN_CHANCE) > 6 then
		fail("a town gift's crate is not at its chance", share)
	elseif not on and crates > 0 then
		fail("a town gift gave a crate with the switch off", crates)
	else
		count(if on then "source crates" else "sources off")
	end
	bot:leave()

	-- trophies: tiers 3, 8, 13 and 18 of a track
	local AchievementRules = shared("AchievementRules")
	bot = player({ achievements = { counts = { wash = AchievementRules.MAX_COUNT }, tiers = {} } })
	for tier = 1, AchievementRules.MAX_TIER do
		brings(
			`trophy tier {tier}`,
			bot,
			if table.find(Rules.TROPHY_TIERS, tier) then 1 else 0,
			function()
				task.wait(0.4)
				bot:up(AchievementRules.CLAIM_REMOTE, "wash")
			end
		)
		if bot:save().achievements.tiers.wash ~= tier then
			fail("a trophy was not paid", tier, bot:save().achievements.tiers.wash)
		end
	end
	bot:leave()
	-- two from quests, two Daily days, the play gift, town gifts and four trophies
	atLeast(if on then "source crates" else "sources off", 10)
end

-- (oneLookCrate) The Market: one crate for its price, and none to a player with every Legendary.
local function market()
	local Rules, StallRules = shared("CosmeticCrateRules"), shared("TownStallRules")
	local looks, stations = {}, {}
	for _, entry in Rules.inside() do
		if entry.rarity == "Legendary" and entry.kind == "decor" then
			stations[entry.id] = true
		elseif entry.rarity == "Legendary" then
			table.insert(looks, entry.id)
		end
	end
	for who, all in { [1001] = false, [1002] = true } do
		saved(who, {
			coins = 50000,
			bellsItems = if all then looks else {},
			stations = if all then stations else {},
		})
		local bot = join(`Mia{who}`, who)
		local listed = false
		bot.onEvent = function(event, x)
			if event == StallRules.STOCK then
				listed = false
				for _, item in x[1].items do
					listed = listed or item.kind == StallRules.DECOR_CRATE
				end
			end
		end
		task.wait(3)
		bot:near(SpaLayout.townAttachment(StallRules.SPOT).WorldPosition)
		local save = bot:save()
		local coins = save.coins
		local window = StallRules.windowFor(os.time(), true)
		bot:up(StallRules.REMOTE, "s2", window)
		task.wait(1)
		local want = if all then 0 else 1
		if Rules.clean(save.cosmeticCrates) ~= want or (save.decorCrates or 0) ~= 0 then
			fail("the Market gave the wrong crate", all, save.cosmeticCrates, save.decorCrates)
		elseif coins - save.coins ~= want * StallRules.DECOR_CRATE_PRICE then
			fail("the Market took the wrong price for a crate", all, coins - save.coins)
		elseif all and listed then
			fail("the Market still shows the crate to a player with every Legendary")
		else
			count("market")
		end
		bot:leave()
	end
	atLeast("market", 2)
end

function Play.run()
	local Rules, PassWearRules = shared("CosmeticCrateRules"), shared("PassWearRules")
	RS:SetAttribute(`LiveFlag_{shared("FirstWallRules").FLAG}`, false) -- its own play: firstwalls
	saved(901, { cosmeticCrates = Rules.MAX })
	local bot = join("Ann", 901)
	local prize, before
	local function hear()
		bot.onEvent = function(event, x)
			if event == Rules.OPENED then
				prize, before = x[1], x[2]
			end
		end
	end
	hear()
	local function owned()
		return Rules.readOwned(bot:attr(Rules.OWNED_ATTRIBUTE))
	end
	local dry, first = 0, nil
	for _ = 1, 400 do
		if #owned() == #Rules.inside() then
			break
		end
		local save = bot:save()
		if Rules.clean(save.cosmeticCrates) == 0 then
			save.cosmeticCrates = Rules.MAX
		end
		local had, held, coins = owned(), save.cosmeticCrates, save.coins
		local rows = Rules.odds(had)
		local legendary = Rules.hasLuck(had)
		prize = nil
		task.wait(1.1)
		bot:up(Rules.REMOTE)
		if prize == nil then
			fail("a held crate did not open", held)
			break
		end
		count("opened")
		local listed = false
		for _, row in rows do
			listed = listed or row.prize == prize
		end
		if not listed then
			fail("a prize the card did not show", prize)
		end
		if before ~= table.concat(had, ",") then
			fail("the roll was told the wrong looks", before)
		end
		if save.cosmeticCrates ~= held - 1 then
			fail("an open did not take one crate", held, save.cosmeticCrates)
		end
		local pays = Rules.coinsOf(prize)
		if save.coins - coins ~= (pays or 0) then
			fail("a wrong pay", prize, save.coins - coins)
		end
		if pays then
			count("paid coins")
		elseif table.find(had, prize) then
			fail("a look came twice", prize)
		elseif not table.find(owned(), prize) then
			fail("a won look is not owned", prize)
		elseif Rules.decorOf(prize) and not save.stations[prize] then
			fail("a won decor piece does not stand", prize)
		else
			count("looks")
			if Rules.lookOf(prize) then
				first = first or prize
			end
		end
		dry = if Rules.rarityOf(prize) == "Legendary" then 0 else dry + 1
		if legendary and dry >= Rules.LUCK_COUNT then
			fail("no Legendary in time", dry)
		end
	end
	atLeast("looks", #Rules.inside())
	-- worn at once, and there after a rejoin
	local look = Rules.lookOf(first)
	task.wait(1)
	bot:up(PassWearRules.REMOTE, look.kind, first)
	task.wait(1)
	local held = bot:save().cosmeticCrates
	bot:leave()
	task.wait(5)
	bot = join("Ann", 901)
	if #owned() ~= #Rules.inside() then
		fail("looks were lost on a rejoin", #owned())
	end
	if bot:save().cosmeticCrates ~= held then
		fail("crates were lost on a rejoin", held, bot:save().cosmeticCrates)
	end
	local pass = bot:save().catPass
	local slot = PassWearRules.slotOf(look.kind, first, isOn(PassWearRules.SLOT_FLAG))
	if type(pass) ~= "table" or type(pass.wear) ~= "table" or pass.wear[slot] ~= first then
		fail("a won look is not worn", look.kind, first)
	end
	-- nobody opens what they do not hold
	bot:save().cosmeticCrates = 0
	hear()
	prize = nil
	task.wait(1.1)
	bot:up(Rules.REMOTE)
	if prize ~= nil then
		fail("a crate nobody holds opened", prize)
	end
	bot:leave()

	-- the two Main Quests that bring one: the crate and its notice once, with the coins
	local GuideRules = shared("GuideRules")
	local base = GuideRules.baseFor(isOn)
	for id, finish in
		{
			spaTier2 = function(save)
				save.stations.SpaTier2 = true
			end,
			hotel = function(save)
				save.stations.CatHotel = true
				save.expansionUnlocked = true
			end,
		}
	do
		local at
		for place = base + 1, base + 60 do
			local step = GuideRules.stepNow(place, isOn)
			if step and step.id == id then
				at = place
				break
			end
		end
		if at == nil then
			fail("no such Main Quest", id)
			continue
		end
		saved(902, { guide = { at = at, count = 0 } })
		bot = join("Bea", 902)
		local notices = 0
		bot.onEvent = function(event, x)
			if
				event == "Notice"
				and x[2] == `Main Quest: {Rules.plusText(1)}!`
				and x[3] == Rules.ICON
			then
				notices += 1
			end
		end
		task.wait(2)
		if Rules.clean(bot:save().cosmeticCrates) ~= 0 then
			fail("a Main Quest crate before the quest was done", id)
		end
		finish(bot:save())
		task.wait(5)
		if bot:attr("GuideAt") == at then
			fail("the Main Quest is not paid", id)
		elseif bot:save().cosmeticCrates ~= Rules.MAIN_QUESTS[id] or notices ~= 1 then
			fail("a Main Quest crate did not come once", id, bot:save().cosmeticCrates, notices)
		else
			count("quest crates")
		end
		bot:leave()
		task.wait(5)
	end
	atLeast("quest crates", 2)
	market()
	sources(true)
	sources(false)
end

return Play
