--!nocheck
-- epic (issue 4732, switch firstEpic): twenty brand new players. The first cat after Suds must be the Epic, with a common
-- cat's easy wash, paid once as an Epic and counted by the Main Quest; the cats after it are rolled. A player who
-- leaves before washing it, or whose cat was replaced unwashed, still gets it first; one who was served never does.
local Play = {
	issue = 4732,
	about = "the first cat after Suds is an Epic, paid once and easy to wash",
	seconds = 50,
	selftest = {
		{ off = { "firstEpic" }, want = { "the first cat after Suds is no Epic" } },
	},
}

function Play.run()
	local Rules, CatRules, GuideRules =
		shared("FirstEpicRules"), shared("CatRules"), shared("GuideRules")
	local function isEpic(kind)
		return CatRules.rank(CatRules.rarityOf(kind) or "Common") >= CatRules.rank("Epic")
	end
	local function openBox(bot)
		bot:up("RequestCat")
		task.wait(1)
		bot:up("RequestOpenBox")
		bot:nearTub()
		bot:up("RequestPlaceKitten")
	end
	local function wash(bot)
		bot.paid = nil
		task.wait(16)
		bot:report("ReportScrubbed")
		for _ = 1, 30 do
			bot:report("ReportBrushStroke")
		end
		bot:report("RequestPickBow", SpaRules.BOWS[1])
		for _ = 1, 25 do
			bot:report("RequestPhoto")
			task.wait(1)
			if bot.paid then
				return true
			end
		end
		fail("a finished wash never paid", bot.name, bot.stage and bot.stage.name)
		return false
	end
	local function toTub(bot)
		bot.cat = nil
		for _ = 1, 60 do
			if bot:carry() == CarryRules.ARMS then
				break
			end
			bot:up("RequestCat")
			bot:nearCounter(1)
			bot:up("RequestTakeCat", 1)
			task.wait(1)
		end
		for _ = 1, 20 do
			if bot.cat then
				return true
			end
			bot:nearTub()
			bot:up("RequestPlaceCat")
			task.wait(1)
		end
		fail("no cat went into the tub", bot.name)
		return false
	end
	local function checkFirst(bot)
		local cat = bot.cat
		if not isEpic(cat.kind) then
			fail("the first cat after Suds is no Epic", bot.name, cat.kind)
			return
		end
		count("Epic first cats")
		if table.concat(cat.needs, " ") ~= "mud tangles" or cat.dirt ~= 1 then
			fail("its wash is longer than a common cat's", table.concat(cat.needs, " "), cat.dirt)
		end
		if bot:attr(Rules.ATTRIBUTE) ~= cat.kind then
			fail("the device is not told which cat it is", bot.name, bot:attr(Rules.ATTRIBUTE))
		end
	end

	local after = {}
	for index = 1, 20 do
		local bot = join("Epic" .. index, 600 + index)
		local dirtOf = bot.got
		bot.got = function(self, event, ...)
			dirtOf(self, event, ...)
			if event == "CatReady" then
				self.cat.dirt = select(7, ...)
			end
		end
		openBox(bot)
		if not wash(bot) then
			continue
		end
		if index == 1 then -- leaves with the cat still on the counter
			task.wait(3)
			bot:leave()
			task.wait(5)
			local again = join("Epic1", 601)
			again.got = bot.got
			bot = again
		end
		if not toTub(bot) then
			continue
		end
		checkFirst(bot)
		if index == 2 then -- half washed, then replaced after a whole visit's time, with others in the line by now
			bot:report("ReportScrubbed")
			task.wait(170)
			local id = bot.cat.id
			if not toTub(bot) or bot.cat.id == id then
				fail("the cat was not replaced", bot.name)
			end
			checkFirst(bot)
			count("cats replaced")
		end
		local save = bot:save()
		local before = save.coins
		local at = bot:attr(GuideRules.AT_ATTRIBUTE)
		local kind = bot.cat.kind
		if wash(bot) then
			task.wait(0.5)
			local recap = bot.paid.recap
			if recap == nil or recap.cat ~= kind then
				fail("the recap shows another cat", bot.name, recap and recap.cat)
			end
			-- the quest "Wash 2 cats" (Suds is the first) is done by this wash and pays by itself (mainQuestNow)
			local quest = GuideRules.stepNow(at, isOn)
			if bot:attr(GuideRules.AT_ATTRIBUTE) ~= at + 1 then
				fail(
					"the Main Quest did not count it",
					bot.name,
					at,
					bot:attr(GuideRules.AT_ATTRIBUTE)
				)
			elseif save.coins - before ~= bot.paid.coins + quest.coins then
				fail(
					"the wash paid another sum than its recap and the quest",
					save.coins - before,
					bot.paid.coins,
					quest.coins
				)
			end
			if save.coins < WorkerRules.priceOf("Jo", isOn) then
				fail("Jo cannot be hired after the first wash", save.coins)
			end
			if bot:attr(Rules.ATTRIBUTE) ~= nil then
				fail("the mark stays after the pay", bot.name)
			end
			count("paid")
			local coins = save.coins
			bot:report("RequestPhoto")
			task.wait(1)
			if save.coins > coins + 5 then
				fail("it paid twice", save.coins - coins)
			end
		end
		if index <= 6 and toTub(bot) then
			table.insert(after, bot.cat.kind)
		end
		bot:leave()
		task.wait(4)
	end
	local scripted = 0
	for _, kind in after do
		if kind == Rules.KIND then
			scripted += 1
		end
	end
	if scripted > 2 then
		fail("the cat keeps coming after the first customer", scripted, #after)
	end
	-- a save past its first customer
	saved(650, { stars = 5, coins = 50 })
	local old = join("Old", 650)
	toTub(old)
	if old:attr(Rules.ATTRIBUTE) ~= nil then
		fail("a served save is given the first cat", old:attr(Rules.ATTRIBUTE))
	end
	atLeast("Epic first cats", 21)
	atLeast("cats replaced", 1)
	atLeast("paid", 20)
end

return Play
