--!nocheck
-- builder (issue 4735, switch builderGone): the Second Builder pass has left the game. Nothing sells it or a Finish now,
-- an owner gets one swap worth as much, once, also after a rejoin, and a late Finish now receipt pays coins.
local Play = {
	issue = 4735,
	about = "what owners of the Second Builder pass get now it is gone",
	seconds = 20,
	selftest = {
		{
			off = { "builderGone" },
			want = { "an owner's swap was not said once", "a Finish now can still be bought" },
		},
	},
}

function Play.before()
	game.GameId = 10778775478 -- the dev game, before anything loads, so its products have ids (Products)
end

function Play.run()
	local Gone, Passes, Products = shared("BuilderGoneRules"), shared("Passes"), shared("Products")
	local Every = shared("AllPassesRules").KEY
	local Market = game:GetService("MarketplaceService")
	local WAIT = services.BuilderGoneService.SAY_AFTER + 2
	local function expect(ok, what, ...)
		count("checks")
		if not ok then
			fail(what, ...)
		end
	end
	local function said(bot, words)
		local n = 0
		for _, text in bot.notices do
			if string.find(tostring(text), words, 1, true) then
				n += 1
			end
		end
		return n
	end
	-- joins as `id`, waits for the swap and looks at what it was; then the same save again
	local function owner(id, passes, more, words, given)
		local changes = more or {}
		changes.passes = passes
		changes.workers = if passes.Lou then { Lou = WorkerRules.newWorker(os.time()) } else {}
		saved(id, changes)
		local before = changes.coins or 20000
		local bot = join(`Owner{id}`, id)
		task.wait(WAIT)
		local save = bot:save()
		expect(said(bot, "second builder is now") == 1, "an owner's swap was not said once", id, said(bot, "second builder is now"))
		expect(said(bot, words) == 1, "an owner's swap is the wrong one", id, words, table.concat(bot.notices, " / "))
		expect(given(save, before, bot), "an owner's swap is not in the save", id, words)
		expect(said(bot, "works here now") == 0, "the swap is said twice", id)
		local coins, workers = save.coins, 0
		for _ in save.workers do
			workers += 1
		end
		bot:leave()
		task.wait(3)
		local again = join(`Owner{id}`, id)
		task.wait(WAIT)
		local now, workersNow = again:save(), 0
		for _ in now.workers do
			workersNow += 1
		end
		expect(said(again, "second builder is now") == 0, "a rejoin gives the swap again", id)
		expect(now.coins - coins < 1500 and workersNow == workers, "a rejoin changes what the swap gave", id, coins, now.coins)
		again:leave()
		task.wait(3)
	end
	owner(1101, { SecondBuilder = true }, nil, "an Extra Worker", function(save)
		return save.passes.Lou == true and save.workers.Lou ~= nil
	end)
	owner(1102, { [Every] = true, Lou = true }, nil, "Pack", function(save)
		return next(save.packs or {}) ~= nil
	end)
	owner(1103, { SecondBuilder = true, Lou = true }, nil, "second pet slot", function(save)
		return save.passes.SecondPetSlot == true
	end)
	owner(
		1104,
		{ SecondBuilder = true, Lou = true, SecondPetSlot = true },
		{ packs = table.clone(shared("LooksPackRules").KEYS) },
		"2000 coins",
		function(save, before)
			return save.coins >= before + Gone.COINS
		end
	)

	-- a player without it: nothing said, no prompt for the pass or a Finish now, a late receipt pays coins once
	saved(1105, {})
	local bot = join("Plain", 1105)
	task.wait(WAIT)
	expect(said(bot, "second builder") == 0, "a player with no pass gets a swap")
	Server.telemetry = {}
	bot:up("RequestPass", "SecondBuilder")
	task.wait(1)
	for _, entry in Server.telemetry do
		expect(entry.name ~= "purchase_step", "the gone pass can still be bought")
	end
	for tier, worth in Gone.FINISH_COINS do
		local key = `FinishTier{tier}`
		expect(not services.PurchaseService.priced(key), "a Finish now still has a price", key)
		expect(not services.PurchaseService.prompt(bot.player, key), "a Finish now can still be bought", key)
		local coins = bot:save().coins
		for _ = 1, 2 do -- Roblox may send a receipt twice
			Market.ProcessReceipt({
				ProductId = Products.id(key),
				PlayerId = bot.player.UserId,
				PurchaseId = `late-{tier}`,
				CurrencyType = Enum.CurrencyType.Robux,
				CurrencySpent = 10,
			})
		end
		expect(bot:save().coins == coins + worth, "a late Finish now is not paid once", key, bot:save().coins - coins, worth)
	end
	-- Every Pass bought here now was sold without the builder: no swap
	UIShim.fire(UIShim.eventOf(Market, "PromptGamePassPurchaseFinished"), bot.player, shared("AllPassesRules").id(), true)
	task.wait(2)
	expect(bot:save().passes[Every] == true, "Every Pass was not granted")
	expect(said(bot, "second builder") == 0, "a new Every Pass gets the swap too")
	-- the Starter Pack: its helper comes with it, and says nothing beside the pack's own line
	saved(1106, {})
	local starter = join("Starter", 1106)
	task.wait(WAIT)
	Market.ProcessReceipt({
		ProductId = Products.id("StarterPack"),
		PlayerId = starter.player.UserId,
		PurchaseId = "starter-1",
		CurrencyType = Enum.CurrencyType.Robux,
		CurrencySpent = 99,
	})
	task.wait(2)
	local save = starter:save()
	expect(save.passes.Lou == true and save.workers.Lou ~= nil, "the Starter Pack gives no Extra Worker")
	expect(save.passes.SecondBuilder == nil, "the Starter Pack still gives the Second Builder")
	expect(said(starter, "Extra Worker") == 1, "the Starter Pack does not say its helper once", table.concat(starter.notices, " / "))
	expect(said(starter, "second builder") == 0, "the Starter Pack's buyer gets a swap too")
	bot:leave()
	starter:leave()
	atLeast("checks", 40)
end

return Play
