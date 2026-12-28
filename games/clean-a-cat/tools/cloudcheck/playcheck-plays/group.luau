--!nocheck
-- (issue 4507) The group tile: what a join pays, once, also when Roblox is slow to show the join; and its X.
local Play = {
	issue = 4507,
	about = "what a group join pays, once, and the tile's X",
	seconds = 18,
}

function Play.run()
	local GroupAskRules = shared("GroupAskRules")
	local FreeRewardRules = shared("FreeRewardRules")
	local GroupCratesRules, LiveFlags = shared("GroupCratesRules"), shared("LiveFlags")
	local boost = GroupAskRules.boostSeconds(LiveFlags.isOn) -- (issue 4748) 10 minutes with groupGift on, else 15
	local each = GroupCratesRules.count(LiveFlags.isOn) -- (issue 4511) three gift crates with groupCrates on
	local function due(bot)
		task.wait(1.5)
		return bot:attr(GroupAskRules.ATTRIBUTE) == true
	end
	local function crates(bot)
		return bot:save().crates[CrateRules.GIFT_KIND] or 0
	end
	local function lucky(bot)
		return bot:save().checkin.lucky or 0
	end
	local function verify(bot, said)
		bot:up("VerifyGroup", said)
		task.wait(1)
	end
	local function expect(ok, what, ...)
		count("checks")
		if not ok then
			fail(what, ...)
		end
	end
	-- `bot` was just paid for joining: its crates, the coins and the whole boost, and the tile goes
	local function paid(bot, coins, what)
		local left = lucky(bot)
		expect(crates(bot) == each, `{what}: {each} gift crates`, crates(bot))
		expect(
			bot:save().coins == coins + FreeRewardRules.LIKE_COINS,
			`{what}: the coins`,
			coins,
			bot:save().coins
		)
		expect(
			left > boost - 45 and left <= boost,
			`{what}: {boost // 60} minutes of 2x coins`,
			left
		)
		expect(not due(bot), `{what}: the tile went`)
	end
	local function start(name, id, changes)
		saved(id, changes)
		return join(name, id)
	end

	local bot = start("Joiner", 401, {})
	expect(due(bot), "the tile is due for a player with no group gift")
	task.wait(16) -- StarterService looks every 15 s
	expect(
		bot:save().asks.starterShown ~= true,
		"the Starter Pack is not counted as seen under the tile"
	)
	local coins = bot:save().coins
	verify(bot, "joined") -- not a member: the device's word alone pays nothing
	expect(
		crates(bot) == 0 and bot:save().coins == coins and lucky(bot) == 0,
		"the prompt's word alone pays nothing"
	)
	expect(not due(bot), "the tile waits while the gift is on its way")
	task.wait(40)
	expect(crates(bot) == 0, "nothing is paid before Roblox says so")
	Server.members[bot.player] = true -- Roblox's answer comes 40 s late
	task.wait(40)
	paid(bot, coins, "a late answer")
	task.wait(11)
	verify(bot, true)
	verify(bot, "joined")
	bot:up("RequestGiftClaim")
	task.wait(3)
	expect(crates(bot) == each, "a second claim pays no crate", crates(bot))
	expect(lucky(bot) <= boost, "a second claim adds no time", lucky(bot))
	bot:leave()
	task.wait(5)
	bot = join("Joiner", 401)
	verify(bot, "joined")
	expect(
		crates(bot) == each and not due(bot),
		"leaving and coming back pays nothing again",
		crates(bot)
	)
	bot:leave()

	bot = start("Quick", 402, {})
	coins = bot:save().coins
	Server.members[bot.player] = true
	verify(bot, "joined")
	paid(bot, coins, "an answer at once")
	bot:leave()

	bot = start("Promised", 403, {})
	coins = bot:save().coins
	verify(bot, "joined")
	bot:leave() -- gone before Roblox's answer
	task.wait(5)
	local player = Server.join("Promised", 403, true)
	bot = setmetatable({ name = "Promised", seq = 0, notices = {}, player = player }, Bot)
	task.wait(10)
	paid(bot, coins, "a promise kept at the next join")
	bot:leave()

	bot = start("Never", 404, { asks = { [GroupAskRules.WAIT_KEY] = true } })
	expect(due(bot), "a promise Roblox never confirmed brings the tile back")
	bot:up(GroupAskRules.REMOTE, "nonsense")
	expect(due(bot), "a wrong report changes nothing")
	bot:up(GroupAskRules.REMOTE, "no")
	expect(not due(bot), "the X takes the tile away")
	task.wait(16)
	expect(bot:save().asks.starterShown == true, "the Starter Pack is counted once it has the spot")
	bot:leave()
	task.wait(5)
	bot = join("Never", 404)
	expect(not due(bot), "the X is remembered")
	Server.members[bot.player] = true
	coins = bot:save().coins
	verify(bot, true) -- from the Rewards window, after a no
	paid(bot, coins, "a join from Rewards after a no")

	-- (issue 4511) a save that took the one crate before gets the rest once, and is never paid the join again
	bot = start("Before", 406, { giftClaimed = true, crates = { [CrateRules.GIFT_KIND] = 1 } })
	task.wait(2)
	expect(crates(bot) == each, "an earlier join is topped up", crates(bot))
	bot:leave()
	task.wait(5)
	bot = join("Before", 406)
	task.wait(2)
	expect(crates(bot) == each, "the top up comes once", crates(bot))
	bot:leave()

	-- (issue 4748) someone already in the group, their gift not taken yet: with groupGift on nobody asks them to join
	saved(407, {})
	player = Server.join("Member", 407, true)
	bot = setmetatable({ name = "Member", seq = 0, notices = {}, player = player }, Bot)
	task.wait(3)
	expect(due(bot) == not GroupAskRules.gifts(LiveFlags.isOn), "a member is not asked to join")
	coins = bot:save().coins
	verify(bot, "joined") -- and the gift is still theirs, from Rewards
	paid(bot, coins, "a member's gift")
	bot:leave()

	bot = join("New", 405) -- no save yet
	expect(
		not due(bot),
		"a new player sees no tile in the first minutes",
		bot:attr("GuideAt"),
		bot:save().playSeconds
	)
	atLeast("checks", 32)
end

return Play
