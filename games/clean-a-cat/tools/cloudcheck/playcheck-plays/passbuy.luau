--!nocheck
-- passbuy (issue 4769, switch catPassPaid): the CatPass paid track bought in every season, each the same way, because
-- no check opens Roblox's own purchase window and a new season's product is first bought by a player. A press opens that
-- season's product and no other; the receipt unlocks the track and pays the levels reached, once; an owner is not asked
-- again; nothing sells in a season's last minutes; and last season's receipt that comes late gives the season running.
local Play = {
	issue = 4769,
	about = "the CatPass paid track, bought in every season",
	seconds = 8,
	warnings = { "CatPassService: a season 1 receipt was honoured" }, -- the late one, on purpose
	selftest = {
		{ off = { "catPassPaid" }, want = { "the press opened the wrong Roblox prompt" } },
	},
}

function Play.before()
	game.GameId = 10778775478 -- the dev game, before anything loads, so its products have ids (Products)
end

function Play.run()
	local CatPassRules, ChristmasRules = shared("CatPassRules"), shared("ChristmasRules")
	local Products = shared("Products")
	local Market = game:GetService("MarketplaceService")
	local LEVEL = 9
	local granted = Enum.ProductPurchaseDecision.PurchaseGranted
	local function expect(ok, what, ...)
		count("checks")
		if not ok then
			fail(what, ...)
		end
	end
	local function clock(at)
		WS:SetAttribute(ChristmasRules.SHIFT_ATTRIBUTE, at - os.time())
	end
	local function press(bot)
		task.wait(3) -- the buy remote's own limit
		table.clear(Server.prompts)
		bot:up(CatPassRules.BUY_REMOTE)
		task.wait(1)
		local got = {}
		for _, one in Server.prompts do
			table.insert(
				got,
				`{one.what} {one.id}{if one.player == bot.player then "" else " for somebody else"}`
			)
		end
		return table.concat(got, ", ")
	end
	local function receipt(bot, key, id)
		local answer = Market.ProcessReceipt({
			ProductId = Products.id(key),
			PlayerId = bot.player.UserId,
			PurchaseId = id,
			CurrencyType = Enum.CurrencyType.Robux,
			CurrencySpent = 199,
		})
		task.wait(1)
		return answer
	end
	local function start(name, id, season)
		saved(id, {
			catPass = {
				season = season.number,
				points = LEVEL * 100,
				free = {},
				paid = {},
				items = {},
			},
		})
		local bot = join(name, id)
		task.wait(3)
		return bot
	end

	local ids = {}
	for gameId, list in Products.IDS_BY_GAME do
		for _, season in CatPassRules.SEASONS do
			local id = list[season.product]
			expect(id ~= nil and id > 0, "a season has no product to sell", gameId, season.product)
			expect(
				ids[id] == nil,
				"two seasons or two games share a product",
				gameId,
				season.product,
				id
			)
			ids[id] = true
		end
	end

	task.wait(2) -- the prices are read
	for number, season in CatPassRules.SEASONS do
		local who = `season {number}`
		clock(season.startsAt + 3600)
		local bot = start(`Buy{number}`, 1300 + number, season)
		local pass = bot:save().catPass
		expect(
			pass.season == number and pass.points == LEVEL * 100,
			"the save left its season",
			who,
			pass.season
		)
		expect(pass.owned ~= true, "the track is owned before it is bought", who)
		local asked = press(bot)
		expect(
			asked == `product {Products.id(season.product)}`,
			"the press opened the wrong Roblox prompt",
			who,
			asked
		)
		expect(bot:save().catPass.owned ~= true, "the press alone unlocked the track", who)

		local before = bot:save().coins
		expect(
			receipt(bot, season.product, `pass-{number}`) == granted,
			"the receipt was refused",
			who
		)
		pass = bot:save().catPass
		expect(pass.owned == true, "the track is still locked after the receipt", who)
		local coins = 0
		for level, reward in CatPassRules.rewards(season, CatPassRules.PAID) do
			local key = tostring(level)
			expect(
				(pass.paid[key] == true) == (level <= LEVEL),
				"the wrong paid levels were given",
				who,
				level
			)
			if level <= LEVEL and reward.kind == "coins" then
				coins += reward.coins
			elseif level <= LEVEL and CatPassRules.KEPT[reward.kind] and not reward.event then
				expect(
					pass.items[CatPassRules.itemKey(reward)] == true,
					"a paid look was not given",
					who,
					reward.item
				)
			end
		end
		local after = bot:save().coins
		expect(
			coins > 0 and after - before >= coins,
			"the paid coins did not arrive",
			who,
			after - before,
			coins
		)
		expect(
			receipt(bot, season.product, `pass-{number}`) == granted,
			"the receipt was refused",
			who,
			"again"
		)
		expect(bot:save().coins == after, "one receipt paid twice", who, bot:save().coins - after)
		expect(press(bot) == "", "an owner is asked to buy again", who)
		bot:leave()

		clock(season.endsAt - 300)
		bot = start(`Late{number}`, 1320 + number, season)
		expect(press(bot) == "", "it sells in the season's last minutes", who)
		bot:leave()

		local last = CatPassRules.SEASONS[number - 1]
		if last then
			clock(season.startsAt + 3600)
			bot = start(`Slow{number}`, 1340 + number, season)
			expect(
				receipt(bot, last.product, `slow-{number}`) == granted,
				"the receipt was refused",
				who,
				"late"
			)
			pass = bot:save().catPass
			expect(
				pass.owned == true and pass.season == number,
				"a late receipt gave no paid track",
				who
			)
			bot:leave()
		end
	end
	WS:SetAttribute(ChristmasRules.SHIFT_ATTRIBUTE, nil)
	atLeast("checks", 80)
end

return Play
