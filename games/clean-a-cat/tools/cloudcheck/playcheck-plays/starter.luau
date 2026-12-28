--!nocheck
-- starter (issue 4746, switch starterTwenty): the Starter Pack's 20 minutes. They start when the Join group offer is
-- answered and never before, are given once, count on through a rejoin, and at zero the pack is gone; a buy started
-- before zero is still granted. A press on it opens one Roblox prompt, for the pack, on that player's screen (issue 4747).
local Play = {
	issue = 4746,
	about = "when the Starter Pack's 20 minutes start and end, and that nobody gets them twice",
	seconds = 26,
	selftest = {
		{
			off = { "starterTwenty" },
			want = {
				"the pack is on offer before the group offer is answered",
				"the clock is not 20 minutes",
			},
		},
	},
}

function Play.before()
	game.GameId = 10778775478 -- the dev game, before anything loads, so its products have ids (Products)
end

function Play.run()
	local StarterRules, GroupAskRules = shared("StarterRules"), shared("GroupAskRules")
	local GiftRules, Products = shared("GiftRules"), shared("Products")
	local Market = game:GetService("MarketplaceService")
	local LENGTH = StarterRules.TWENTY_SECONDS
	local wasOn = isOn(StarterRules.TWENTY_FLAG)
	RS:SetAttribute("LiveFlag_starterAlways", false) -- dev only: with it an offer that is over runs again
	local function expect(ok, what, ...)
		count("checks")
		if not ok then
			fail(what, ...)
		end
	end
	local function ends(bot)
		return bot:attr(StarterRules.ENDS_ATTRIBUTE)
	end
	-- seconds until `at`; never longer than the 20 minutes, so a wrong end is reported and not waited for
	local function left(at)
		return math.clamp((at or 0) - os.time(), 3, LENGTH)
	end
	-- the clock of `bot` was started within the last few seconds
	local function fresh(bot, who)
		local at = ends(bot)
		local seconds = at and at - os.time()
		expect(
			seconds ~= nil and seconds > LENGTH - 8 and seconds <= LENGTH,
			"the clock is not 20 minutes",
			who,
			seconds
		)
		return at
	end
	local function start(name, id, changes, member)
		saved(id, changes)
		if not member then
			return join(name, id)
		end
		local player = Server.join(name, id, true)
		local bot = setmetatable({ name = name, seq = 0, notices = {}, player = player }, Bot)
		task.wait(5)
		return bot
	end
	-- (issue 4747) what the last press opened: one Roblox prompt, on this player's screen, for this product
	local opened = {}
	UIShim.classMethods.PromptProductPurchase.fn = function(_, player, id)
		table.insert(opened, `{player.Name} {id}`)
	end
	local function prompts(bot)
		Server.telemetry = {}
		table.clear(opened)
		bot:up("RequestStarter")
		task.wait(1)
		local n = 0
		for _, entry in Server.telemetry do
			if entry.name == "purchase_step" then
				n += 1
			end
		end
		return n
	end
	local function buy(bot, id)
		Market.ProcessReceipt({
			ProductId = Products.id("StarterPack"),
			PlayerId = bot.player.UserId,
			PurchaseId = id,
			CurrencyType = Enum.CurrencyType.Robux,
			CurrencySpent = 99,
		})
		task.wait(2)
	end

	-- the X
	local bot = start("Xed", 1201, {})
	task.wait(30)
	expect(bot:attr(GroupAskRules.ATTRIBUTE) == true, "the group offer never came")
	expect(ends(bot) == nil, "the pack is on offer before the group offer is answered", "Xed")
	expect(prompts(bot) == 0, "the pack can be bought before its clock starts")
	bot:up(GroupAskRules.REMOTE, "no")
	task.wait(2)
	local at = fresh(bot, "the X")
	expect(prompts(bot) == 1, "the pack can not be bought while its clock runs")
	local asked = table.concat(opened, ", ")
	expect(asked == `Xed {Products.id("StarterPack")}`, "the press opened the wrong Roblox prompt", asked)
	task.wait(120)
	expect(ends(bot) == at, "the clock moved", "waiting", at, ends(bot))
	bot:leave()
	task.wait(60)
	bot = join("Xed", 1201)
	task.wait(3)
	expect(ends(bot) == at, "the clock moved", "a rejoin", at, ends(bot))
	RS:SetAttribute("LiveFlag_starterTwenty", false) -- turned off for a while: the same offer, no second one
	task.wait(2)
	expect(
		bot:save().starterEndsAt == at,
		"the clock moved",
		"the switch off",
		at,
		bot:save().starterEndsAt
	)
	RS:SetAttribute("LiveFlag_starterTwenty", wasOn)
	task.wait(left(at) - 3)
	expect(ends(bot) == at, "the pack went before zero")
	task.wait(5)
	expect(ends(bot) == nil, "the pack is still there after zero")
	expect(prompts(bot) == 0, "the pack can be bought after zero")
	task.wait(30)
	expect(
		ends(bot) == nil and bot:save().starterEndsAt == at,
		"the offer came twice",
		"after zero"
	)
	-- Roblox's prompt was up at zero: the receipt comes after it
	buy(bot, "starter-late")
	expect(bot:save().passes.SecondPetSlot == true, "a buy started before zero was not granted")
	bot:leave()
	task.wait(5)
	bot = join("Xed", 1201)
	task.wait(3)
	expect(ends(bot) == nil, "the offer came twice", "a rejoin after zero")
	bot:leave()

	-- a join, slow at Roblox: it counts from the player's join, and the group offer does not come back over the pack
	bot = start("Joined", 1202, {})
	task.wait(3)
	bot:up(GiftRules.VERIFY_REMOTE, GroupAskRules.JOINED)
	task.wait(2)
	at = fresh(bot, "a join")
	bot:leave()
	task.wait(5)
	bot = join("Joined", 1202)
	task.wait(5)
	expect(ends(bot) == at, "the clock moved", "an unconfirmed join", at, ends(bot))
	expect(
		bot:attr(GroupAskRules.ATTRIBUTE) ~= true,
		"the group offer stands over the running pack"
	)
	task.wait(left(at) + 3)
	expect(ends(bot) == nil, "the pack is still there after zero")
	expect(bot:attr(GroupAskRules.ATTRIBUTE) == true, "an unconfirmed join never asks again")
	bot:leave()

	-- a member is not asked: at once
	bot = start("Member", 1203, {}, true)
	fresh(bot, "a member")
	buy(bot, "starter-member")
	expect(ends(bot) == nil, "a buyer still sees the pack")
	bot:leave()

	-- saves from the 72 hours: time left gives the 20 minutes once the group offer is answered; none left gives nothing
	bot = start("Left", 1204, { starterEndsAt = os.time() + 40 * 3600 })
	task.wait(5)
	expect(ends(bot) == nil, "the pack is on offer before the group offer is answered", "Left")
	bot:up(GroupAskRules.REMOTE, "no")
	task.wait(2)
	fresh(bot, "72 hours not over")
	bot:leave()
	bot = start("Answered", 1205, {
		starterEndsAt = os.time() + 40 * 3600,
		asks = { [GroupAskRules.NO_KEY] = true },
	})
	task.wait(3)
	fresh(bot, "answered before")
	bot:leave()
	bot = start("Over", 1206, {
		starterEndsAt = os.time() - 60,
		asks = { [GroupAskRules.NO_KEY] = true },
	})
	task.wait(20)
	expect(ends(bot) == nil, "an offer that was over came back")
	bot:leave()

	-- a part of the pack owned: no offer, so no clock
	bot = start("Owner", 1207, {
		passes = { SecondPetSlot = true },
		asks = { [GroupAskRules.NO_KEY] = true },
	})
	task.wait(5)
	expect(ends(bot) == nil and bot:save().starterEndsAt == 0, "an owner's clock was started")
	bot:leave()

	-- a new player: nothing in the first minutes
	bot = join("New", 1208)
	task.wait(20)
	expect(
		ends(bot) == nil and bot:save().starterEndsAt == 0,
		"a new player's clock runs in the tutorial"
	)
	bot:leave()

	-- dev's starterAlways: an offer that is over runs again, 20 minutes at a time
	RS:SetAttribute("LiveFlag_starterAlways", true)
	bot = start("Again", 1209, {
		starterEndsAt = os.time() - 60,
		asks = { [GroupAskRules.NO_KEY] = true },
	})
	task.wait(3)
	fresh(bot, "starterAlways")
	bot:leave()
	atLeast("checks", 29)
end

return Play
