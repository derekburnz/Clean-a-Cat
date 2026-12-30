--!nocheck
-- shampooGift (issue 5353, switch shampooGift): the Main Quest "Use Bubble Shampoo" for a player who has some from a
-- gift, as the 5 minute play gift brings. It turns on by itself and the quest is done and paid once, whether the gift
-- came before the quest or on it, and for a save that waited on the quest since an earlier visit. On any other quest a
-- gift still waits for Use, what else is ready stays, and with nothing held the pack is still the way.
local Play = {
	issue = 5353,
	about = "gifted Bubble Shampoo turns on by itself on its Main Quest",
	seconds = 2,
	selftest = {
		{ off = { "shampooGift" }, want = { "the gifted shampoo: the quest, gift on the quest" } },
	},
}

function Play.run()
	local GuideRules, SaveSchema = shared("GuideRules"), shared("SaveSchema")
	local place = {}
	for index, step in GuideRules.TEN do
		place[step.id] = GuideRules.TEN_BASE + index
	end
	local READY, SHAMPOO, SOAP = SupplyRules.READY_ATTRIBUTE, SupplyRules.SHAMPOO, SupplyRules.SOAP
	local paid = {}
	services.Telemetry.onEvent(function(player, name, _, fields)
		if name == "guide_done" then
			paid[player] = (paid[player] or "") .. fields[1] .. ","
		end
	end)
	local bots = 0
	local function new(id, more)
		bots += 1
		local changes = {
			guide = { at = place[id], count = 0 },
			coins = 100,
			workers = { Jo = { mode = "first", level = 1, hiredAt = os.time() - 600 } },
		}
		for key, value in more or {} do
			changes[key] = value
		end
		saved(5350 + bots, changes)
		return join("Gift" .. bots, 5350 + bots)
	end
	local function expect(what, got, want)
		if got ~= want then
			fail("the gifted shampoo", what, `{got}, not {want}`)
		end
		count("looks")
	end
	local function done(what, bot, ready)
		task.wait(3)
		expect(`the quest, {what}`, bot:attr("GuideAt"), place.secondTub)
		expect(`paid, {what}`, paid[bot.player], "shampooUse,")
		expect(`ready, {what}`, bot:attr(READY), ready)
	end

	-- the play gift's own Claim, while the quest is up
	local bot = new("shampooUse")
	local save = bot:save()
	save.playGifts = { day = SaveSchema.day(save, os.time()), seconds = 301, got = 1 }
	task.wait(2)
	expect("the quest with nothing held", bot:attr("GuideAt"), place.shampooUse)
	bot:up("RequestPlayGift")
	expect("the play gift's uses", SupplyRules.count(save.supplies, SHAMPOO), 2)
	done("gift on the quest", bot, SHAMPOO)
	expect("uses spent by it", SupplyRules.count(save.supplies, SHAMPOO), 2)
	-- put away after the quest it stays away
	Server.send(bot.player, "RequestReadySupply", SHAMPOO, false)
	task.wait(3)
	expect("put away after the quest", bot:attr(READY), nil)
	bot:leave()

	-- got before the quest, or on an earlier visit; the soap that is on stays on
	bot = new("shampooUse", { supplies = { [SHAMPOO] = 2, [SOAP] = 2 }, supplyReady = SOAP })
	done("held before it", bot, `{SHAMPOO},{SOAP}`)
	bot:leave()

	-- another quest: it waits for Use, until the shampoo's own quest comes up
	bot = new("hireJo", { workers = {} })
	services.SupplyService.give(bot.player, SHAMPOO, 2)
	task.wait(3)
	expect("ready on another quest", bot:attr(READY), nil)
	bot:save().coins = 5000
	bot:up("RequestHireWorker", "Jo")
	task.wait(3)
	expect("the quests from Jo on", paid[bot.player], "hireJo,shampooUse,")
	expect("ready from Jo on", bot:attr(READY), SHAMPOO)
	bot:leave()
	atLeast("looks", 13)
end

return Play
