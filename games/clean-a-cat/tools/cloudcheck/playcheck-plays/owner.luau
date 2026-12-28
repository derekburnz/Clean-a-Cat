--!nocheck
-- owner (issue 4714, switch ownerSpectateTime): the game's owner spectates players and is told how long each has played.
-- The numbers must match this play's own clock, a save still loading is answered once it is in, and nobody but the
-- owner ever gets an answer, whatever they send.
local Play = {
	issue = 4714,
	about = "the play time the game's owner is told while spectating, and nobody else",
	seconds = 15,
}

function Play.before()
	-- a real server, where only the group's owner is the owner (in Studio everyone is)
	game.CreatorType, game.CreatorId = Enum.CreatorType.Group, 77
	UIShim.world.internals.methods.IsStudio = function()
		return false
	end
	UIShim.world.internals.methods.GetGroupInfoAsync = function()
		return { Owner = { Id = 801 } }
	end
end

function Play.run()
	local Rules = shared("OwnerModeRules")
	saved(801, {})
	saved(802, { playSeconds = 5000 })
	saved(804, { playSeconds = 90 })
	local answers = {} -- { to, id, total, visit }
	local function hear(bot)
		bot.onEvent = function(event, x)
			if event == Rules.TIME_REMOTE then
				table.insert(answers, { to = bot.name, id = x[1], total = x[2], visit = x[3] })
			end
		end
		return bot
	end
	local function near(got, want)
		return type(got) == "number" and math.abs(got - want) <= 2 -- whole seconds at both ends, and the way there
	end
	-- The one answer since the last look, for `id`, with `total` and `visit` seconds.
	local function expect(when, id, total, visit)
		local got = answers[1]
		if #answers ~= 1 then
			fail("not one answer", when, #answers)
		elseif got.to ~= "Owner" or got.id ~= id then
			fail("the answer is about or for someone else", when, got.to, got.id)
		elseif not near(got.total, total) or not near(got.visit, visit) then
			fail("a wrong play time", when, `{got.total} and {got.visit}, not {total} and {visit}`)
		end
		table.clear(answers)
		count("answers")
	end
	local function silent(when)
		if #answers > 0 then
			fail("an answer nobody may have", when, answers[1].to, answers[1].id)
		end
		table.clear(answers)
		count("refusals")
	end
	local owner = hear(join("Owner", 801))
	local annAt = os.clock()
	local ann = hear(join("Ann", 802))
	local newAt = os.clock()
	local new = hear(join("New", 803))
	owner:up(Rules.SPECTATE_REMOTE, 802)
	expect("a returning player", 802, 5000 + os.clock() - annAt, os.clock() - annAt)
	task.wait(90)
	silent("nothing is sent while the owner only watches")
	owner:up(Rules.SPECTATE_REMOTE, 803)
	expect("a new player", 803, os.clock() - newAt, os.clock() - newAt)
	for _, raw in { 801, 999, 1.5, "802", {} } do
		owner:up(Rules.SPECTATE_REMOTE, raw)
		task.wait(1)
	end
	silent("a target that is no other player here")
	for _, bot in { ann, new } do
		for _, id in { 801, 802, 803 } do
			bot:up(Rules.SPECTATE_REMOTE, id)
			task.wait(0.5)
		end
		bot:up(Rules.MODE_REMOTE, "on")
	end
	task.wait(5)
	silent("a normal player asks")
	if ann:attr(Rules.OWNER_ATTRIBUTE) ~= nil or owner:attr(Rules.OWNER_ATTRIBUTE) ~= true then
		fail("the wrong player is the owner")
	end
	-- a player picked the moment they join: no answer until their save is in, then one
	local lateAt = os.clock()
	local late = Server.join("Late", 804)
	Server.send(owner.player, Rules.SPECTATE_REMOTE, 804)
	task.wait(12)
	if services.DataService.get(late) == nil then
		fail("the save never loaded", "Late")
	end
	local got = answers[1]
	if #answers ~= 1 or got.id ~= 804 or not near(got.total - got.visit, 90) then
		fail("a player picked while joining", #answers, got and got.total, got and got.visit)
	elseif got.visit > os.clock() - lateAt then
		fail("a visit longer than the player is here", got.visit)
	end
	table.clear(answers)
	-- the watched player leaves, then the owner stops: no error, no answer
	Server.leave(late)
	task.wait(5)
	owner:up(Rules.SPECTATE_REMOTE, 804)
	owner:up(Rules.SPECTATE_REMOTE, nil)
	task.wait(3)
	silent("after the watched player left")
	-- off: spectating works, no time is sent; on again while watching: it comes
	RS:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. Rules.TIME_FLAG, false)
	owner:up(Rules.SPECTATE_REMOTE, 802)
	task.wait(3)
	silent("the switch is off")
	RS:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. Rules.TIME_FLAG, true)
	task.wait(0.5)
	expect("the switch goes on", 802, 5000 + os.clock() - annAt, os.clock() - annAt)
	owner:leave()
	ann:leave()
	new:leave()
	atLeast("answers", 3)
	atLeast("refusals", 5)
end

return Play
