--!nocheck
-- bells (issue 4744, switch bellsGone): saves that hold Winter Bells things join with the event taken out. Each gets the
-- crates and coins of the design's table once, keeps its looks and pets and never sees a bell again, a CatPass buyer
-- finds every level filled, and the town's gifts still come.
local Play = {
	issue = 4744,
	about = "Winter Bells taken out: what a save held is swapped once, looks and pass levels stay",
	seconds = 2,
}

function Play.run()
	local BellSwapRules, ChristmasRules = shared("BellSwapRules"), shared("ChristmasRules")
	local CatPassRules, CosmeticCrateRules = shared("CatPassRules"), shared("CosmeticCrateRules")
	local TownGiftRules = shared("TownGiftRules")
	if not (isOn("bellsGone") and isOn("cosmeticCrates") and isOn("christmasEvent")) then
		fail("the switches this play needs are off")
		return
	end
	local function expect(ok, what, ...)
		count("checks")
		if not ok then
			fail(what, ...)
		end
	end
	local function crates(bot)
		return CosmeticCrateRules.clean(bot:save().cosmeticCrates)
	end
	local function clean(bot, who)
		local save = bot:save()
		local gacha = save.bellsGacha or {}
		expect((save.bells or 0) == 0, `{who}: bells are left`, save.bells)
		expect((gacha.free or 0) + (gacha.shards or 0) == 0, `{who}: rolls or shards are left`)
		expect(save.bellsEnded == true and save.bellsSwapped == true, `{who}: the save is not marked`)
		for _, text in bot.notices do
			expect(string.find(string.lower(tostring(text)), "bell") == nil, `{who}: a notice names bells`, text)
		end
	end

	expect(WS:GetAttribute(ChristmasRules.ON_ATTRIBUTE) ~= true, "the event still runs")
	local stations = WS:FindFirstChild("EventBooth", true)
	expect(stations == nil or #stations:GetChildren() == 0, "a booth still stands")

	-- written out here on purpose: a change of the table must be made in both places
	local CASES = {
		{ "Bella", { bells = 1240, bellsGacha = { rolls = 3, pity = 4, shards = 60, paid = 0, free = 1 } }, 16, 400 },
		{ "Rob", { bells = 0, bellsGacha = { rolls = 3, pity = 0, shards = 50, paid = 50, free = 0 } }, 0, 2000 },
		{ "Rich", { bells = 4530 }, 40, 5300 },
		{ "Late", { bells = 0, bellsEnded = true, bellsGacha = { rolls = 9, pity = 0, shards = 30, paid = 0, free = 0 } }, 2, 0 },
		{ "Newt", {}, 0, 0 },
	}
	for index, case in CASES do
		local who, changes, wantCrates, wantCoins = case[1], case[2], case[3], case[4]
		changes.bellsItems = { "SantaHat" }
		changes.bellsSource = { SantaHat = "bells" }
		changes.catPass = { wear = { outfit = "SantaHat" } }
		saved(700 + index, changes)
		local bot = join(who, 700 + index)
		task.wait(2)
		local save = bot:save()
		expect(crates(bot) == wantCrates, `{who}: the wrong crates`, crates(bot), wantCrates)
		expect(save.coins == 20000 + wantCoins, `{who}: the wrong coins`, save.coins - 20000, wantCoins)
		clean(bot, who)
		local want = BellSwapRules.text({ crates = wantCrates, coins = wantCoins })
		expect(
			(want == nil) or table.find(bot.notices, want) ~= nil,
			`{who}: no pop up says what came`,
			table.concat(bot.notices, " / ")
		)
		-- the look is owned and worn as before
		expect(table.find(save.bellsItems, "SantaHat") ~= nil, `{who}: a look is gone`)
		expect(save.catPass.wear and save.catPass.wear.outfit == "SantaHat", `{who}: a look came off`)
		-- (rejoin) nothing comes twice
		local coins = save.coins
		bot:leave()
		task.wait(5)
		bot = join(who, 700 + index)
		task.wait(2)
		expect(crates(bot) == wantCrates and bot:save().coins == coins, `{who}: swapped twice`)
		-- an older server added bells since: coins, no crates
		if index == 1 then
			bot:save().bells = 30
			bot:leave()
			task.wait(5)
			bot = join(who, 700 + index)
			task.wait(2)
			expect(crates(bot) == wantCrates, "late bells gave a crate")
			expect(bot:save().coins == coins + 300, "late bells were not paid", bot:save().coins - coins)
			clean(bot, "late bells")
		end
		bot:leave()
		task.wait(1)
		count("swaps")
	end

	-- the CatPass, bought: every level of both tracks gives something, no bell, and the crates of the free track
	local season = CatPassRules.seasonAt(CatPassRules.now())
	if season and season.event then
		saved(720, {
			bellsItems = { "LitTree" },
			bellsSource = { LitTree = "bells" },
			catPass = {
				season = season.number,
				points = CatPassRules.LEVELS * CatPassRules.LEVEL_POINTS,
				owned = true,
				free = { ["9"] = true }, -- claimed while it gave a globe roll: it stays claimed
				paid = {},
			},
		})
		local bot = join("Pat", 720)
		task.wait(2)
		local wantCrates = 0
		for _, track in { CatPassRules.FREE, CatPassRules.PAID } do
			for level, reward in CatPassRules.rewards(season, track) do
				if track == CatPassRules.FREE and level == 9 then
					continue
				end
				if reward.kind == "cosmetic" then
					wantCrates += reward.count
				end
				expect(reward.kind ~= "bells" and reward.kind ~= "roll", `the pass gives {reward.text}`, level)
				local before, notices, looks = bot:save().coins, #bot.notices, #bot:save().bellsItems
				local had = reward.kept and table.find(bot:save().bellsItems, reward.item) ~= nil
				task.wait(0.3)
				bot:up(CatPassRules.CLAIM_REMOTE, track, level)
				task.wait(0.1)
				expect(#bot.notices > notices, `a pass level gave nothing: {track}`, level)
				if had then
					count("owned looks")
					expect(bot:save().coins - before >= 1000, "an owned look paid nothing", bot:save().coins - before)
				elseif reward.kept then
					count("new looks")
					expect(#bot:save().bellsItems == looks + 1, "a pass look did not come", reward.item)
				end
			end
		end
		expect(crates(bot) == wantCrates and wantCrates == 7, "the pass gave the wrong crates", crates(bot), wantCrates)
		local own = bot:save().catPass.items
		for _, look in season.paid do
			expect(own[`{look.kind}:{look.item}`] == true, "the season's own look did not come", look.item)
		end
		clean(bot, "Pat")
		bot:leave()
		task.wait(1)
		atLeast("owned looks", 1)
		atLeast("new looks", 4)
	else
		fail("season 1 does not run on this play's day")
	end

	-- (issue 4976) a buyer whose season looks were lost before the fix gets them at the join, once, and wears nothing new
	local function lost(uid)
		local paid, free = {}, {}
		for level = 1, 20 do
			paid[tostring(level)], free[tostring(level)] = true, true
		end
		saved(uid, {
			bellsItems = { "ReindeerAntlers", "StringLights" },
			bellsSource = { ReindeerAntlers = "robux", StringLights = "robux" },
			catPass = {
				season = 1,
				points = 20 * CatPassRules.LEVEL_POINTS,
				owned = true,
				free = free,
				paid = paid,
				wear = { outfit = "ReindeerAntlers", theme = "StringLights" },
			},
		})
	end
	local function hasLooks(bot, who)
		local pass = bot:save().catPass
		for level, reward in CatPassRules.rewards(CatPassRules.SEASONS[1], CatPassRules.PAID, nil, false, nil, false) do
			if level <= 20 and CatPassRules.KEPT[reward.kind] then
				count("looks back")
				expect(pass.items[CatPassRules.itemKey(reward)] == true, `{who}: a lost look did not come back`, reward.item)
			end
		end
		for _, look in CatPassRules.SEASONS[1].free do
			expect(pass.items[`{look.kind}:{look.item}`] == nil, `{who}: a free look nobody lost came`, look.item)
		end
		expect(
			pass.wear.outfit == "ReindeerAntlers" and pass.wear.theme == "StringLights",
			`{who}: what was worn changed`
		)
		local owned = 0
		for _ in pass.items do
			owned += 1
		end
		return owned
	end
	lost(722)
	local lola = join("Lola", 722)
	task.wait(2)
	local owned, coinsThen = hasLooks(lola, "Lola"), lola:save().coins
	expect(lola:save().catPass.points == 20 * CatPassRules.LEVEL_POINTS, "Lola: the points changed")
	lola:leave()
	task.wait(5)
	lola = join("Lola", 722)
	task.wait(2)
	expect(hasLooks(lola, "Lola again") == owned and lola:save().coins == coinsThen, "Lola: given twice")
	lola:leave()
	task.wait(1)

	-- season 2 starts: what season 1 still owes comes from the same lists, once
	saved(721, {
		catPass = { season = 1, points = 9 * CatPassRules.LEVEL_POINTS, owned = true, free = { ["4"] = true }, paid = {} },
	})
	local realGame = game.GameId
	game.GameId = shared("Products").DEV_GAME_ID -- the test clock moves there only
	WS:SetAttribute(ChristmasRules.SHIFT_ATTRIBUTE, CatPassRules.SEASONS[2].startsAt + 3600 - os.time())
	if CatPassRules.seasonAt(CatPassRules.now()) ~= CatPassRules.SEASONS[2] then
		fail("the clock did not move to season 2")
	end
	local last = join("Sue", 721)
	task.wait(3)
	expect(last:save().catPass.season == 2, "the save is not in season 2", last:save().catPass.season)
	expect(crates(last) == 1, "season 1's end paid the wrong crates", crates(last))
	expect(#(last:save().bellsItems or {}) >= 2, "season 1's end gave no winter looks", #(last:save().bellsItems or {}))
	clean(last, "Sue")
	last:leave()
	task.wait(5)
	last = join("Sue", 721)
	task.wait(3)
	expect(crates(last) == 1, "season 1's end paid twice", crates(last))
	last:leave()
	-- (issue 4976) one who first comes back in season 2 gets the lost looks too, before the levels are cleared
	lost(723)
	local late = join("Tardy", 723)
	task.wait(3)
	expect(late:save().catPass.season == 2, "Tardy is not in season 2", late:save().catPass.season)
	hasLooks(late, "Tardy")
	late:leave()
	WS:SetAttribute(ChristmasRules.SHIFT_ATTRIBUTE, nil)
	game.GameId = realGame
	task.wait(1)

	-- turned on while a player is in: the swap comes at once; washes and gifts then give no bell
	RS:SetAttribute("LiveFlag_bellsGone", false)
	task.wait(1)
	expect(WS:GetAttribute(ChristmasRules.ON_ATTRIBUTE) == true, "the event does not run with the switch off")
	saved(730, { bells = 250 })
	local bot = join("Flip", 730)
	task.wait(2)
	expect(crates(bot) == 0 and bot:save().bells >= 250, "swapped with the switch off")
	local bells, coins = bot:save().bells, bot:save().coins
	RS:SetAttribute("LiveFlag_bellsGone", true)
	task.wait(1)
	expect(WS:GetAttribute(ChristmasRules.ON_ATTRIBUTE) ~= true, "the event still runs after the switch")
	expect(crates(bot) >= bells // 100, "no swap for a player who is in", crates(bot))
	expect(bot:save().coins >= coins + bells % 100 * 10, "no coins for a player who is in")
	clean(bot, "Flip")

	-- the town's gifts still come and pay (their spots need Roblox's own rays, so one is opened here by hand)
	expect(
		TownGiftRules.running(
			isOn(TownGiftRules.FLAG),
			isOn(TownGiftRules.EVENT_FLAG),
			ChristmasRules.running(ChristmasRules.on(), ChristmasRules.now()),
			true,
			CosmeticCrateRules.on()
		),
		"no town gifts with the event out"
	)
	for _ = 1, 20 do
		local got
		bot.onEvent = function(event)
			got = got or event == TownGiftRules.REMOTE
		end
		expect(services.TownGiftService.openFor(bot.player, Vector3.zero), "a town gift did not open")
		task.wait(0.2)
		expect(got, "a town gift showed nothing")
	end
	clean(bot, "Flip")
	bot:leave()
	atLeast("swaps", #CASES)
	atLeast("looks back", 12)
end

return Play
