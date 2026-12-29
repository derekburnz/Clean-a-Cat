--!nocheck
-- groupPassed (issue 5143, switch packAfterGift): a group offer nobody tapped for two minutes gives its spot to the
-- Starter Pack, once, and never sooner; it is not saved as declined, and the two never stand there together.
local Play = {
	issue = 5143,
	about = "an ignored group offer starts the Starter Pack's 20 minutes, once and not before two minutes",
	seconds = 8,
	selftest = { { off = { "packAfterGift" }, want = { "the pack did not start" } } },
}

function Play.before()
	game.GameId = 10778775478 -- the dev game, so its products have ids (Products)
end

function Play.run()
	local StarterRules, GroupAskRules = shared("StarterRules"), shared("GroupAskRules")
	local GiftRules = shared("GiftRules")
	RS:SetAttribute("LiveFlag_starterAlways", false) -- dev only: with it an offer that is over runs again
	local function expect(ok, what, ...)
		count("checks")
		if not ok then
			fail(what, ...)
		end
	end
	local function gift(bot)
		return bot:attr(GroupAskRules.ATTRIBUTE) == true
	end
	local function pack(bot)
		return bot:attr(StarterRules.ENDS_ATTRIBUTE)
	end
	local function ignore(bot)
		bot:up(GroupAskRules.REMOTE, "ignored")
		task.wait(2)
		expect(not (gift(bot) and pack(bot)), "both offers have the spot")
	end

	saved(1301, { playSeconds = 170 }) -- under GiftRules.LIGHT_AT, when the tab comes by itself, to the end of the first visit
	local bot = join("Ignores", 1301)
	task.wait(60)
	expect(gift(bot), "the group offer never came")
	ignore(bot) -- a device that says so too early
	expect(gift(bot) and pack(bot) == nil, "the pack started before two minutes")
	expect(
		bot:attr(GiftRules.LIT_ATTRIBUTE) ~= true,
		"the gift's tab in Rewards came with the offer still there"
	)
	task.wait(70)
	ignore(bot)
	local at = pack(bot)
	expect(at ~= nil, "the pack did not start")
	expect(not gift(bot), "the gift kept the spot")
	expect(bot:save().asks[GroupAskRules.NO_KEY] ~= true, "the gift was saved as declined")
	expect(bot:save().giftClaimed ~= true, "the gift was lost")
	task.wait(5) -- GiftService looks every 5 seconds
	expect(
		bot:attr(GiftRules.LIT_ATTRIBUTE) == true,
		"the gift has no tab in Rewards once it left the spot"
	)
	task.wait(20)
	ignore(bot)
	expect(pack(bot) == at, "the clock started again")
	bot:leave()
	task.wait(5)
	bot = join("Ignores", 1301)
	task.wait(4)
	expect(pack(bot) == at and not gift(bot), "a rejoin changed the offer")
	task.wait(StarterRules.TWENTY_SECONDS)
	expect(pack(bot) == nil, "the pack is still there after its 20 minutes")
	expect(gift(bot), "the gift is not offered again after the pack")
	task.wait(130)
	ignore(bot)
	expect(gift(bot) and pack(bot) == nil, "the gift left for a pack that is over")
	bot:leave()
end

return Play
