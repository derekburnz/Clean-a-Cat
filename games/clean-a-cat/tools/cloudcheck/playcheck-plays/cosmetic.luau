--!nocheck
-- cosmetic (issue 4743, switch cosmeticCrates): Cosmetic Crates opened one at a time until every look is won. No look
-- comes twice, only a finished rarity pays, a Legendary comes at the 20th crate at the latest, the card's own list held
-- the prize, a look can be worn at once, and all of it is there after a rejoin.
local Play = {
	issue = 4743,
	about = "Cosmetic Crates opened until every look is won",
	seconds = 2,
}

function Play.run()
	local Rules, PassWearRules = shared("CosmeticCrateRules"), shared("PassWearRules")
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
		if #owned() == #Rules.LOOKS then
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
		else
			count("looks")
			first = first or prize
		end
		dry = if Rules.rarityOf(prize) == "Legendary" then 0 else dry + 1
		if legendary and dry >= Rules.LUCK_COUNT then
			fail("no Legendary in time", dry)
		end
	end
	atLeast("looks", #Rules.LOOKS)
	-- worn at once, and there after a rejoin
	local look = Rules.lookOf(first)
	task.wait(1)
	bot:up(PassWearRules.REMOTE, look.kind, first)
	task.wait(1)
	local held = bot:save().cosmeticCrates
	bot:leave()
	task.wait(5)
	bot = join("Ann", 901)
	if #owned() ~= #Rules.LOOKS then
		fail("looks were lost on a rejoin", #owned())
	end
	if bot:save().cosmeticCrates ~= held then
		fail("crates were lost on a rejoin", held, bot:save().cosmeticCrates)
	end
	local pass = bot:save().catPass
	if type(pass) ~= "table" or type(pass.wear) ~= "table" or pass.wear[look.kind] ~= first then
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
			if event == "Notice" and x[2] == `Main Quest: {Rules.plusText(1)}!` and x[3] == Rules.ICON then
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
end

return Play
