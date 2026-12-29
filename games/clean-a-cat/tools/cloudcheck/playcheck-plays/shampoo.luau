--!nocheck
-- shampoo (issue 4700): the quest "Buy Bubble Shampoo" on the real server. The first pack costs 10 coins (or all a
-- poorer player has), once a save: never again for a fast second tap, a rejoin, a save past the quest or one that
-- bought before. (shampooOn, issue 5159) A pack or a Market kit bought is ready with no press on Use, and stays so
-- over a rejoin; a gift waits for Use.
local Play = {
	issue = 4700,
	about = "the first Bubble Shampoo pack costs 10 coins, once a save",
	seconds = 2,
	selftest = {
		{ off = { "shampooFirst" }, want = { "the first shampoo" } },
		{ off = { "shampooOn" }, want = { "the first shampoo: ready with the buy" } },
	},
}

function Play.run()
	RS:SetAttribute("LiveFlag_questTen", false) -- the list before the ten (the play ten has them)
	local GuideRules = shared("GuideRules")
	local FULL = SupplyRules.info(SupplyRules.SHAMPOO, isOn(SupplyRules.SHOP_FLAG)).price
	local BASE = GuideRules.VARIETY_BASE
	local place = {}
	for at = BASE + 1, BASE + #GuideRules.VARIETY do
		place[GuideRules.stepNow(at, isOn).id] = at
	end
	local bots = 0
	local function new(id, coins, more)
		bots += 1
		local changes = { guide = { at = place[id], count = 0 }, coins = coins }
		for key, value in more or {} do
			changes[key] = value
		end
		saved(800 + bots, changes)
		return join("Sham" .. bots, 800 + bots)
	end
	local function held(bot)
		return SupplyRules.count(bot:save().supplies, SupplyRules.SHAMPOO)
	end
	-- what one press on Buy takes, and the uses it gives
	local function press(bot)
		local save = bot:save()
		local coins, packs = save.coins, held(bot)
		Server.send(bot.player, "RequestBuySupply", SupplyRules.SHAMPOO)
		task.wait(0.1) -- before the quest's own pay (GoalAutoRules.beat)
		count("presses")
		return coins - save.coins, held(bot) - packs
	end
	local function expect(what, got, want)
		if got ~= want then
			fail("the first shampoo", what, `{got}, not {want}`)
		end
		count("looks")
	end

	-- plenty of coins, few and none: the pack is bought, then Use is the quest
	for _, coins in { 5000, 85, 10, 4, 0 } do
		local bot = new("shampooBuy", coins)
		expect("shown as the first", bot:attr(SupplyRules.FIRST_ATTRIBUTE), true)
		expect("coins before the buy", bot:save().coins, coins)
		local took, got = press(bot)
		expect(`price with {coins} coins`, took, math.min(10, coins))
		expect("uses in the pack", got, 10)
		expect("shown after the buy", bot:attr(SupplyRules.FIRST_ATTRIBUTE), nil)
		expect("ready with the buy", bot:attr(SupplyRules.READY_ATTRIBUTE), SupplyRules.SHAMPOO)
		-- a second tap of the same finger buys nothing
		local again, more = press(bot)
		expect("the fast second tap", again + more, 0)
		task.wait(2)
		expect("the quest after the buy", bot:attr("GuideAt"), place.shampoo1)
		-- a rejoin between the buy and Use
		local id = bot.player.UserId
		bot:leave()
		task.wait(5)
		bot = join("Again" .. bots, id)
		expect("the quest after a rejoin", bot:attr("GuideAt"), place.shampoo1)
		expect("the pack after a rejoin", held(bot), 10)
		expect("ready after a rejoin", bot:attr(SupplyRules.READY_ATTRIBUTE), SupplyRules.SHAMPOO)
		Server.send(bot.player, "RequestReadySupply", SupplyRules.SHAMPOO, false)
		task.wait(0.1)
		expect("put away", bot:attr(SupplyRules.READY_ATTRIBUTE), nil)
		bot:save().coins = 5000
		task.wait(2)
		expect("the second pack", (press(bot)), FULL)
		Server.send(bot.player, "RequestReadySupply", SupplyRules.SHAMPOO, true)
		task.wait(0.1)
		expect("Use", bot:attr(SupplyRules.READY_ATTRIBUTE), SupplyRules.SHAMPOO)
		bot:leave()
	end
	-- an old save past the quest bought its first pack at the full price
	local old = new("shampoo1", 5000, { supplies = { [SupplyRules.SHAMPOO] = 3 } })
	expect("an old save's price tag", old:attr(SupplyRules.FIRST_ATTRIBUTE), nil)
	expect("an old save's pack", (press(old)), FULL)
	old:leave()
	-- bought before the quest came up: the quest is paid by itself, with no gift of coins and no second cheap pack
	local early = new("hireJo", 90)
	expect("bought early", (press(early)), 10)
	task.wait(2)
	early:save().guide = { at = place.shampooBuy, count = 0 }
	local coins = early:save().coins
	task.wait(1.5)
	expect("the quest of an early buyer", early:attr("GuideAt"), place.shampoo1)
	expect("an early buyer's pay", early:save().coins - coins, GuideRules.BUY_STEP.coins)
	early:save().coins = 5000
	expect("an early buyer's second pack", (press(early)), FULL)
	-- a gift waits for Use, a kit bought does not; the soap that was on stays on
	local kit = new("hireJo", 5000)
	local Supply = services.SupplyService
	Supply.give(kit.player, SupplyRules.SHAMPOO, 3)
	expect("ready with a gift", kit:attr(SupplyRules.READY_ATTRIBUTE), nil)
	Supply.give(kit.player, SupplyRules.SOAP, 3)
	Server.send(kit.player, "RequestReadySupply", SupplyRules.SOAP, true)
	task.wait(0.1)
	Supply.giveBought(kit.player, { { item = SupplyRules.SHAMPOO, uses = 5 } }, 100)
	expect(
		"ready with a kit",
		kit:attr(SupplyRules.READY_ATTRIBUTE),
		`{SupplyRules.SHAMPOO},{SupplyRules.SOAP}`
	)
	atLeast("looks", 60)
end

return Play
