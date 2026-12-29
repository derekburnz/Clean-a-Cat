--!nocheck
-- prompts (issue 4711, switch shopFunnelV2): which of Roblox's purchase prompts the Shop's funnel counts. Only one asked
-- for from the Shop, or a window it opened, in the visit that is open; the x2 coins button after it closed is not one.
-- And (issue 4752) that each thing the Shop sells opens its own prompt, once a click.
local Play = {
	issue = 4711,
	about = "which purchase prompts the Shop's funnel counts",
	seconds = 36,
	selftest = {
		{ off = { "shopFunnelV2" }, want = { "the Shop's funnel counts wrong" } },
	},
}

function Play.before()
	game.GameId = 10778775478 -- the dev game, before anything loads, so its products have ids (Products)
end

function Play.run()
	local Rules, Passes, Products = shared("ShopTrackRules"), shared("Passes"), shared("Products")
	local Market = game:GetService("MarketplaceService")
	local bot = join("Pam", 801)
	task.wait(2) -- the prices are read
	-- what went out since the last look: the Shop funnel's steps, and each purchase_step as "item what place"
	local function expect(when, steps, buys)
		task.wait(1)
		local gotSteps, gotBuys = {}, {}
		for _, entry in Server.telemetry do
			local step = string.match(entry.name, "^shop_v%d:%d+$")
			if step then
				table.insert(gotSteps, step)
			elseif entry.name == "purchase_step" then
				local x = entry.fields
				table.insert(gotBuys, `{x.CustomField01} {x.CustomField02} {x.CustomField03 or "?"}`)
			end
		end
		Server.telemetry = {}
		count("looks")
		if table.concat(gotSteps, ", ") ~= steps then
			fail("the Shop's funnel counts wrong", when, `"{table.concat(gotSteps, ", ")}", not "{steps}"`)
		end
		if table.concat(gotBuys, ", ") ~= buys then
			fail("purchase_step says the wrong place", when, `"{table.concat(gotBuys, ", ")}", not "{buys}"`)
		end
	end
	local function shop(...)
		bot:up(Rules.REMOTE, ...)
	end
	local function open()
		bot:up("ReportStep", "shop", "opened") -- what shop_v1 hears
		shop("tab", "Featured")
	end
	local function pass(key, place)
		bot:up("RequestPass", key, place)
		task.wait(1)
	end
	local function answer(key, bought)
		UIShim.fire(UIShim.eventOf(Market, "PromptGamePassPurchaseFinished"), bot.player, Passes.id(key), bought)
	end
	Server.telemetry = {}

	open()
	shop("hidden")
	shop("done")
	pass("DoubleCoins")
	answer("DoubleCoins", false)
	expect("the x2 coins button after the Shop closed", "shop_v2:1", "DoubleCoins prompt other, DoubleCoins cancelled other")

	open()
	shop("tap", "DoubleCoins", "buy")
	pass("DoubleCoins")
	answer("DoubleCoins", false)
	shop("tap", "DoubleCoins", "buy")
	pass("DoubleCoins")
	expect(
		"a price tapped twice in the Shop",
		"shop_v2:1, shop_v2:2, shop_v2:3",
		"DoubleCoins prompt shop, DoubleCoins cancelled shop, DoubleCoins prompt shop"
	)
	shop("hidden")
	shop("done")
	answer("DoubleCoins", true)
	expect("a buy after the Shop closed", "shop_v2:4", "DoubleCoins granted shop")

	open()
	shop("hidden")
	shop("away")
	pass("Lou")
	expect("a prompt in a window that is not the Shop's", "shop_v2:1", "Lou prompt other")

	shop("tab", "Featured")
	shop("tap", "ThankYou", "buy")
	services.PurchaseService.prompt(bot.player, "ThankYou")
	Market.ProcessReceipt({
		ProductId = Products.id("ThankYou"),
		PlayerId = bot.player.UserId,
		PurchaseId = "prompts-1",
		CurrencyType = Enum.CurrencyType.Robux,
		CurrencySpent = 1,
	})
	expect(
		"a product bought in the Shop",
		"shop_v2:2, shop_v2:3, shop_v2:4",
		"ThankYou prompt shop, ThankYou granted shop"
	)
	bot:leave()

	-- (issue 5142, switch momentOffer) a row in play names its place, and an unknown word is no place
	bot = join("Mo", 803)
	task.wait(2)
	Server.telemetry = {}
	for _, place in shared("MomentOfferRules").PLACES do
		pass("DoubleCoins", place)
		answer("DoubleCoins", false)
		expect(`the offer at {place}`, "", `DoubleCoins prompt {place}, DoubleCoins cancelled {place}`)
	end
	pass("DoubleCoins", "nowhere")
	answer("DoubleCoins", false)
	expect("a place nobody knows", "", "DoubleCoins prompt other, DoubleCoins cancelled other")
	bot:leave()

	-- (issue 4752) what the Shop's page asks for with one click on a price (joincheck.luau, "shop:prices") opens Roblox's
	-- prompt for that very thing, once. The Starter Pack's own prompt is in the play "starter".
	local AllPassesRules, CatPassRules = shared("AllPassesRules"), shared("CatPassRules")
	local LooksPackRules, ThankYouRules = shared("LooksPackRules"), shared("ThankYouRules")
	local buyer = join("Bea", 802)
	task.wait(2)
	local function opens(what, id, remote, ...)
		table.clear(Server.prompts)
		buyer:up(remote, ...)
		task.wait(1.5)
		count("clicks")
		local got = {}
		for _, one in Server.prompts do
			table.insert(got, `{one.what} {one.id}{if one.player == buyer.player then "" else " for somebody else"}`)
		end
		if id == nil or id == 0 or table.concat(got, ", ") ~= `{what} {id}` then
			fail("a click opened the wrong prompt", `{remote} {(...) or ""}`, `"{table.concat(got, ", ")}", not "{what} {id}"`)
		end
	end
	for _, key in { "DoubleCoins", "SecondPetSlot", "GoldenSponge", "Lou" } do
		opens("pass", Passes.id(key), "RequestPass", key)
	end
	opens("pass", AllPassesRules.id(), "RequestPass", AllPassesRules.KEY)
	for _, key in LooksPackRules.KEYS do
		opens("product", Products.id(key), LooksPackRules.REMOTE, key)
		task.wait(1) -- one prompt after another, 2.5 seconds apart: the next pack opens its own (LooksPackRules.PROMPT_SECONDS)
	end
	opens("product", Products.id(ThankYouRules.PRODUCT), "RequestThankYou")
	local season = CatPassRules.seasonAt(CatPassRules.now())
	if season then
		opens("product", Products.id(season.product), CatPassRules.BUY_REMOTE)
	end
	buyer:leave()
	atLeast("looks", 9)
	atLeast("clicks", 10)
end

return Play
