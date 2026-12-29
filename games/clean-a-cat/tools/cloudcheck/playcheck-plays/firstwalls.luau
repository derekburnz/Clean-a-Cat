--!nocheck
-- firstwalls (issue 5200, switch firstWalls): a player with no patterned wallpaper finishes "Open a crate" and gets one
-- Cosmetic Crate. It opens to one of the four wallpapers its card showed: in the save, not on, the luck count as it was.
-- Put on, it is worn and stays after a rejoin. The next crate is the usual one. Open all gives one wallpaper and the
-- usual prizes after it. A player with a patterned wallpaper, or with the switch off, gets no crate and no wallpaper.
local Play = {
	issue = 5200,
	about = "The first Cosmetic Crate holds a wallpaper, and it is put on",
	seconds = 2,
}

function Play.run()
	local Rules, First = shared("CosmeticCrateRules"), shared("FirstWallRules")
	local PassWearRules, Pattern = shared("PassWearRules"), shared("PatternLookRules")
	local GuideRules, OpenAll = shared("GuideRules"), shared("OpenAllRules")
	for _, flag in First.NEEDS do
		RS:SetAttribute(`LiveFlag_{flag}`, true)
	end
	RS:SetAttribute(`LiveFlag_{First.FLAG}`, true)
	RS:SetAttribute(`LiveFlag_{OpenAll.FLAG}`, true)

	local function placeOf(id)
		local base = GuideRules.baseFor(isOn)
		for place = base + 1, base + 60 do
			local step = GuideRules.stepNow(place, isOn)
			if step and step.id == id then
				return place
			end
		end
		return nil
	end
	local at = placeOf(First.QUEST)
	if at == nil then
		fail("no such Main Quest", First.QUEST)
		return
	end
	local function walls(bot)
		local pass = bot:save().catPass
		return Pattern.owned(pass and pass.wear)
	end
	local function worn(bot)
		return bot:attr(Pattern.SIGN_ATTRIBUTE)
	end
	local function owned(bot)
		return Rules.readOwned(bot:attr(Rules.OWNED_ATTRIBUTE))
	end
	local function hear(bot)
		local heard = {}
		bot.onEvent = function(event, x)
			if event == Rules.OPENED then
				heard.prize, heard.before = x[1], x[2]
			elseif event == OpenAll.OPENED then
				heard.haul = OpenAll.read(x[1])
			end
		end
		return heard
	end
	local PET = { id = 1, kind = "Clover", star = 1 }
	-- "Open a crate" done by a player with `wear`: the crates they hold then
	local function quest(who, wear)
		saved(who, { guide = { at = at, count = 0 }, catPass = { wear = wear } })
		local bot = join(`Wall{who}`, who)
		task.wait(2)
		if Rules.clean(bot:save().cosmeticCrates) ~= 0 then
			fail("a crate before the quest was done", who)
		end
		table.insert(bot:save().pets, PET)
		task.wait(5)
		if bot:attr("GuideAt") == at then
			fail("the Main Quest is not paid", who)
		end
		return bot, Rules.clean(bot:save().cosmeticCrates)
	end

	local bot, held = quest(1101, {})
	if held ~= First.CRATES then
		fail("the quest did not bring one crate", held)
	else
		count("quest crates")
	end
	if not First.marked(owned(bot)) or bot:attr(Rules.LUCK_ATTRIBUTE) ~= nil then
		fail("the card does not show the wallpapers", bot:attr(Rules.OWNED_ATTRIBUTE))
	end
	local rows = Rules.odds(owned(bot))
	bot:save().cosmeticLuck = 7
	local heard = hear(bot)
	bot:up(Rules.REMOTE)
	task.wait(1)
	local id = heard.prize
	local listed = false
	for _, row in rows do
		listed = listed or row.prize == id
	end
	if not First.isWall(id) or not listed then
		fail("the first crate gave no wallpaper of its card", id)
		return
	end
	if table.concat(walls(bot), ",") ~= id then
		fail("the wallpaper is not in the save", id, table.concat(walls(bot), ","))
	end
	if worn(bot) ~= nil then
		fail("the wallpaper went on by itself", worn(bot))
	end
	if bot:save().cosmeticLuck ~= 7 or First.marked(owned(bot)) then
		fail("the usual crate is not back", bot:save().cosmeticLuck)
	else
		count("wallpapers")
	end
	bot:up(PassWearRules.REMOTE, PassWearRules.THEME, id)
	task.wait(1)
	if worn(bot) ~= id then
		fail("the wallpaper is not on", worn(bot))
	else
		count("put on")
	end
	bot:save().cosmeticCrates = 1
	bot:up(Rules.REMOTE)
	task.wait(1)
	if heard.prize == id or First.isWall(heard.prize) then
		fail("the second crate gave a wallpaper too", heard.prize)
	else
		count("usual crates")
	end
	bot:leave()
	task.wait(5)
	bot = join("Wall1101", 1101)
	task.wait(2)
	if worn(bot) ~= id or #walls(bot) ~= 1 then
		fail("the wallpaper was lost on a rejoin", worn(bot))
	else
		count("rejoins")
	end
	bot:leave()

	-- Open all: one wallpaper, then the usual prizes
	saved(1102, { cosmeticCrates = 6 })
	bot = join("Wall1102", 1102)
	heard = hear(bot)
	task.wait(1)
	bot:up(OpenAll.REMOTE)
	task.wait(2)
	local papers = 0
	for _, look in heard.haul and heard.haul.looks or {} do
		papers += if First.isWall(look) then 1 else 0
	end
	if papers ~= 1 or #walls(bot) ~= 1 or heard.haul.opened < 6 then
		fail("Open all did not give one wallpaper", papers, #walls(bot), heard.haul)
	else
		count("open all")
	end
	bot:leave()

	-- a wallpaper bought with coins: the crate shows its usual list at once, as it opens to it
	saved(1105, { coins = 5000, cosmeticCrates = 1 })
	bot = join("Wall1105", 1105)
	task.wait(1)
	if not First.marked(owned(bot)) then
		fail("a held crate does not show the wallpapers")
	end
	bot:up(Pattern.REMOTE, "CandyStripes")
	task.wait(1)
	if #walls(bot) ~= 1 or First.marked(owned(bot)) then
		fail("the crate still shows the wallpapers after one was bought", #walls(bot))
	else
		count("bought")
	end
	bot:leave()

	-- none for a player who has one, nor with the switch off
	local wear = {}
	Pattern.give(wear, "CandyStripes")
	bot, held = quest(1103, wear)
	if held ~= 0 or First.marked(owned(bot)) then
		fail("a crate for a player with a patterned wallpaper", held)
	else
		count("no crate")
	end
	bot:leave()
	RS:SetAttribute(`LiveFlag_{First.FLAG}`, false)
	bot, held = quest(1104, {})
	if held ~= 0 or First.marked(owned(bot)) then
		fail("a crate with the switch off", held)
	else
		count("no crate")
	end
	bot:leave()

	for what, least in
		{
			["quest crates"] = 1,
			wallpapers = 1,
			["put on"] = 1,
			["usual crates"] = 1,
			rejoins = 1,
			["open all"] = 1,
			bought = 1,
			["no crate"] = 2,
		}
	do
		atLeast(what, least)
	end
end

return Play
