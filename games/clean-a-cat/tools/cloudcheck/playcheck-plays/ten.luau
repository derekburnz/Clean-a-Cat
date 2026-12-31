--!nocheck
-- ten (issue 4759): the ten step Main Quest. A new player opens the box, washes the first two cats and does each quest
-- with the remote its button sends, on the coins they really have. Each must come up in its order, pay once and send
-- its funnel step, and (questSteps, issue 5135) each step inside it. Then saves from every part of the old list join: they land on the right one of the ten and nothing
-- is paid twice.
local Play = {
	issue = 4759,
	about = "a new player does the ten step Main Quest from start to end, and old saves move on to it with nothing paid twice",
	seconds = 17,
	selftest = {
		{ off = { "questTen" }, want = { "the ten: the first quest" } },
		{ off = { "shampooOn" }, want = { "the ten: Use Bubble Shampoo once it is bought" } },
		-- only the first three findings are kept, and with the switch off these come first
		{ off = { "questSteps" }, want = { "the ten: Build opened before the look at the coins is lost" } },
	},
}

function Play.run()
	local GuideRules, StallRules = shared("GuideRules"), shared("TownStallRules")
	local BASE, TEN = GuideRules.TEN_BASE, GuideRules.TEN
	local IDS = "wash1,hireJo,shampooUse,secondTub,checkin,crate1,petJo,visitStall,spaTier2,hotel"
	local ids, sum = {}, 0
	for _, step in TEN do
		table.insert(ids, step.id)
		sum += step.coins
	end
	if table.concat(ids, ",") ~= IDS then
		fail("the ten are not the spec's", table.concat(ids, ","))
	end
	local paid = {} -- by player: the ids paid, in order
	services.Telemetry.onEvent(function(player, name, _, fields)
		if name == "guide_done" then
			paid[player] = paid[player] or {}
			table.insert(paid[player], fields[1])
		end
	end)
	local function paidOf(bot)
		return table.concat(paid[bot.player] or {}, ",")
	end
	local function expect(what, got, want)
		if got ~= want then
			fail("the ten", what, `{got}, not {want}`)
		end
		count("looks")
	end
	local function funnel()
		local out, old = {}, 0
		for _, entry in Server.telemetry do
			local version, step = string.match(entry.name, "^goals_v(%d):(%d+)$")
			if version == "4" then
				table.insert(out, step)
			elseif version then
				old += 1
			end
		end
		return table.concat(out, ","), old
	end
	Server.telemetry = {}
	local Steps = shared("QuestStepRules")
	local function inside() -- the steps of quest_steps_v1 sent, in order, and how many without the device
		local out, blank = {}, 0
		for _, entry in Server.telemetry do
			local step = string.match(entry.name, "^quest_steps_v1:(%d+)$")
			if step then
				table.insert(out, step)
				blank += if (entry.fields or {}).CustomField01 == "phone" then 0 else 1
			end
		end
		return table.concat(out, ","), blank
	end

	-- a new player, from the box on
	local bot = join("Tess", 901)
	bot:up("ReportStep", "loaded", "phone")
	local function opened(id) -- what the device reports with that quest's window open
		bot:up("ReportStep", Steps.REPORT, id)
		task.wait(1.2)
	end
	local function wash()
		bot.paid = nil
		task.wait(16)
		bot:report("ReportScrubbed")
		task.wait(0.6)
		bot:up("ReportStep", "wash_v2", "foamed")
		bot:up("ReportStep", "wash_v2", "rinsed")
		for _ = 1, 30 do
			bot:report("ReportBrushStroke")
		end
		bot:report("RequestPickBow", SpaRules.BOWS[1])
		for _ = 1, 25 do
			bot:report("RequestPhoto")
			task.wait(1)
			if bot.paid then
				count("washes")
				return
			end
		end
		fail("a finished wash never paid", bot.stage and bot.stage.name)
	end
	local function nextCat()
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
				return
			end
			bot:nearTub()
			bot:up("RequestPlaceCat")
			task.wait(1)
		end
		fail("no cat went into the tub")
	end
	local extra = 0
	local function save(coins) -- washes by hand until the player holds that many
		while bot:save().coins < coins do
			extra += 1
			count("washes for coins")
			if extra > 6 then
				fail("too many washes to pay for the ten", bot:save().coins, coins)
				return
			end
			nextCat()
			wash()
			task.wait(2)
		end
	end
	local function price(id)
		return BuildRules.item(id, isOn).price
	end
	bot:up("RequestCat")
	task.wait(1)
	bot:up("RequestOpenBox")
	bot:nearTub()
	bot:up("RequestPlaceKitten")
	task.wait(1)
	expect("the first quest", bot:attr("GuideAt"), BASE + 1)

	local DO = {
		wash1 = function()
			wash()
			nextCat()
			wash()
		end,
		hireJo = function()
			bot:up("RequestHireWorker", "Jo")
		end,
		shampooUse = function()
			bot:up("RequestBuySupply", SupplyRules.SHAMPOO)
			task.wait(1.2)
			-- (shampooOn, issue 5159) the buy turns it on, which is what the quest asks
			expect("Use Bubble Shampoo once it is bought", bot:attr("GuideAt"), BASE + 4)
		end,
		secondTub = function()
			save(price("SecondTub"))
			bot:up("RequestBuild", "SecondTub")
		end,
		checkin = function()
			bot:up("RequestCheckin")
		end,
		crate1 = function()
			for _, kind in CrateRules.KINDS do
				if (bot:save().crates[kind] or 0) > 0 then
					bot:up("RequestOpenCrate", kind)
					return
				end
			end
			fail("no crate to open after the Daily gift")
		end,
		petJo = function()
			local pet = bot:save().pets[1]
			local slot
			for _, each in CrateRules.slots(bot:save(), true) do
				slot = slot or if string.find(each, "Jo", 1, true) == 1 then each else nil
			end
			bot:up("RequestPlacePet", pet and pet.id, slot)
		end,
		visitStall = function()
			bot:near(SpaLayout.townAttachment(StallRules.SPOT).WorldPosition)
			task.wait(2.2) -- seen in town and at the stand
			bot:up(StallRules.REMOTE, StallRules.FREE_SLOT, StallRules.windowFor(os.time(), true))
		end,
		spaTier2 = function()
			save(price("SpaTier2"))
			bot:up("RequestBuild", "SpaTier2")
		end,
		hotel = function()
			save(price("CatHotel"))
			bot:up("RequestBuild", "CatHotel")
		end,
	}
	for index, step in TEN do
		if bot:attr("GuideAt") ~= BASE + index then
			fail("the ten", `not on {step.id} in its turn`, bot:attr("GuideAt"), paidOf(bot))
			break
		end
		did("quest", step.id, bot:save().coins)
		opened(if index < #TEN then TEN[index + 1].id else "wash1") -- not its turn: counts for nothing
		if step.build then
			save(price(step.build))
			task.wait(1.2)
		end
		if Steps.WINDOWS[step.id] then
			if step.build then
				-- the window opens before the server's once a second look has seen the coins: counted all the same
				local logged = bot:save().funnel
				for _, which in Steps.STEPS do
					if which.quest == index and which.kind == "coins" then
						logged[`quest_steps_v1:did_{which.name}`] = nil
					end
				end
				bot:up("ReportStep", Steps.REPORT, step.id)
				local seen = false
				for _, which in Steps.STEPS do
					seen = seen
						or which.quest == index
							and which.kind == "window"
							and logged[`quest_steps_v1:did_{which.name}`] == true
				end
				if not seen then
					fail("the ten", "Build opened before the look at the coins is lost", step.id)
				end
				task.wait(1.2)
			else
				opened(step.id)
			end
		end
		DO[step.id]()
		for _ = 1, 60 do
			if bot:attr("GuideAt") ~= BASE + index then
				break
			end
			task.wait(0.5)
		end
		expect(`paid up to {step.id}`, paidOf(bot), table.concat(ids, ",", 1, index))
		task.wait(1.5)
	end
	expect("the end", bot:attr("GuideAt"), BASE + #TEN + 1)
	expect("what the ten pay", sum, 825)
	local steps, old = funnel()
	for _ = 1, 60 do -- (countQueue) the ten done this fast is over what one player may send in a minute: some wait
		if string.find(steps, ",11", 1, true) then
			break
		end
		task.wait(1)
		steps, old = funnel()
	end
	expect("the funnel", steps, "1,2,3,4,5,6,7,8,9,10,11")
	expect("old funnels sent", old, 0)
	bot:up("ReportQuestFinale")
	task.wait(5)
	local all = {}
	for index = 1, #Steps.STEPS do
		table.insert(all, tostring(index))
	end
	local got, blank = inside()
	expect("the steps inside the quests", got, table.concat(all, ","))
	expect("steps without the device", blank, 0)
	for _, which in Steps.STEPS do
		-- each detail was seen itself, not filled in by its quest
		-- (but for having the shampoo: with shampooOn the buy is the goal, which fills it in)
		local own = which.kind ~= "shown" and which.kind ~= "goal" and which.name ~= "q3_has_shampoo"
		if own and not bot:save().funnel[`quest_steps_v1:did_{which.name}`] then
			fail("the ten", "a step inside a quest was never seen", which.name)
		end
	end
	bot:leave()
	task.wait(5)
	bot = join("Tess", 901)
	expect("after a rejoin", bot:attr("GuideAt"), BASE + #TEN + 1)
	expect("paid after a rejoin", paidOf(bot), "")
	bot:leave()

	-- old saves: { the old quest they stand on, what they have, the ten's quest they land on, what is paid on the way }
	local function off(flag)
		return flag ~= GuideRules.TEN_FLAG and isOn(flag)
	end
	local VARIETY = GuideRules.VARIETY_BASE
	local place, last = {}, #GuideRules.VARIETY
	for at = VARIETY + 1, VARIETY + last do
		place[GuideRules.stepNow(at, off).id] = at
	end
	local function has(changes, jo, tub)
		if jo then
			changes.workers = { Jo = { mode = "first", level = 1, hiredAt = os.time() - 86400 } }
		end
		if tub then
			changes.stations = { SecondTub = true }
		end
		return changes
	end
	local cases = {
		{ "wash1", {}, 1 },
		{ "hireJo", {}, 2 },
		{ "shampooBuy", has({}, true), 3 },
		{ "secondTub", has({}, true), 4 },
		{ "checkin", has({}, true, true), 5 },
		{ "spaTier2", has({}, true, true), 9 },
		{ false, has({}, true, true), 11 }, -- past the end
		-- done and not paid yet: paid on the old list, once
		{ "secondTub", has({}, true, true), 5, "secondTub" },
	}
	for index, case in cases do
		local id = case[1]
		local at = if id then place[id] else VARIETY + last + 1
		if at == nil then
			fail("no such old quest", id)
			continue
		end
		local changes = case[2]
		changes.guide = { at = at, count = 0 }
		saved(910 + index, changes)
		local old = join("Olly" .. index, 910 + index)
		task.wait(3)
		local what = `an old save at {id or "the end"}`
		expect(what, old:attr("GuideAt"), BASE + case[3])
		expect(what .. ", paid", paidOf(old), case[4] or "")
		local coins = old:save().coins
		old:leave()
		task.wait(5)
		old = join("Olly" .. index, 910 + index)
		task.wait(2)
		expect(what .. ", after a rejoin", old:attr("GuideAt"), BASE + case[3])
		expect(what .. ", paid after a rejoin", paidOf(old), "")
		expect(what .. ", coins after a rejoin", old:save().coins, coins)
		old:leave()
		count("old saves")
	end
	atLeast("old saves", #cases)
	atLeast("washes", 2)
end

return Play
