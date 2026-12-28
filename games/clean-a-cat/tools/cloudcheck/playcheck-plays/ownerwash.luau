--!nocheck
-- ownerwash (issue 4754, switch ownerSpectateWash): the owner spectates a player who washes. Only the watched player's device is told to send its
-- wash, only what it sends then is passed on, checked, and only to the owner who watches that player. Everything else
-- anybody sends is dropped, and every end of the watching is told.
local Play = {
	issue = 4754,
	about = "the wash of a player the owner watches goes to the owner alone",
	seconds = 3,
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
	local Wash = shared("WashWatchRules")
	local SpaLayout = shared("SpaLayout")
	for id = 811, 814 do
		saved(id, {})
	end
	local told, got = {}, {} -- "Name true" for each word to a device; { to, id, wash } for each wash passed on
	local function hear(bot)
		bot.onEvent = function(event, x)
			if event == Wash.WATCHED_REMOTE then
				table.insert(told, `{bot.name} {x[1]}`)
			elseif event == Wash.WASH_REMOTE then
				table.insert(got, { to = bot.name, id = x[1], wash = x[2] })
			end
		end
		return bot
	end
	local function wants(when, words)
		table.sort(told)
		local was = table.concat(told, ", ")
		if was ~= words then
			fail("the wrong devices were told", when, `"{was}"`, `not "{words}"`)
		end
		table.clear(told)
		count("words")
	end
	local function none(when)
		if #got > 0 then
			fail("a wash nobody may have", when, got[1].to, got[1].id)
		end
		table.clear(got)
		count("refusals")
	end
	local function wash(bot, change)
		local tub = SpaLayout.tubSpot(bot.player)
		local packed = Wash.pack({
			id = 1,
			cat = "CleanACat_Cat_Smudge_Dirty_Sit",
			dirt = 2,
			at = tub.Position + Vector3.new(0, 2, 0),
			look = tub.LookVector,
			scale = 1,
			spot = tub.Position,
			facing = tub.LookVector,
			eye = tub.Position + tub.LookVector * 9 + Vector3.new(0, 4, 0),
			view = -tub.LookVector,
			stage = "dirty",
			plan = {},
			bar = "scrub",
			fill = 0.5,
			tool = "CleanACat_Tool_Sponge",
			aim = Vector2.new(0.1, 0),
			down = true,
			beat = nil,
			beatIn = 0,
			left = false,
		})
		for index, value in change or {} do
			packed[index] = value
		end
		return packed
	end
	local function passed(when, bot, stage)
		local last = got[1]
		if #got ~= 1 then
			fail("not one wash passed on", when, #got)
		elseif last.to ~= "Owner" or last.id ~= bot.player.UserId then
			fail("the wash is of or for someone else", when, last.to, last.id)
		elseif stage and (type(last.wash) ~= "table" or last.wash[10] ~= stage) then
			fail("not the wash that was sent", when)
		elseif not stage and last.wash ~= false then
			fail("the end of the wash was not passed on", when)
		end
		table.clear(got)
		count("washes")
	end
	local owner = hear(join("Owner", 801))
	local ann, bo = hear(join("Ann", 811)), hear(join("Bo", 812))
	ann:up(Wash.REPORT_REMOTE, wash(ann))
	bo:up(Wash.REPORT_REMOTE, false)
	owner:up(Wash.REPORT_REMOTE, wash(owner))
	none("nobody watches")
	wants("nobody watches", "")
	-- a normal player asks to watch
	bo:up(Rules.SPECTATE_REMOTE, 811)
	wants("a normal player asks", "")
	ann:up(Wash.REPORT_REMOTE, wash(ann))
	none("a normal player asked")

	owner:up(Rules.SPECTATE_REMOTE, 811)
	wants("the owner watches", "Ann true")
	ann:up(Wash.REPORT_REMOTE, wash(ann))
	passed("the first wash", ann, "dirty")
	ann:up(Wash.REPORT_REMOTE, wash(ann, { [10] = "bath" }))
	passed("the next step", ann, "bath")
	ann:up(Wash.REPORT_REMOTE, false)
	passed("the end", ann, nil)
	bo:up(Wash.REPORT_REMOTE, wash(bo))
	owner:up(Wash.REPORT_REMOTE, wash(owner))
	none("a player nobody watches sends one")
	local far = SpaLayout.tubSpot(ann.player).Position + Vector3.new(500, 0, 0)
	for _, raw in
		{
			true,
			"wash",
			{},
			wash(ann, { [2] = "CleanACat_Pass_Vip" }),
			wash(ann, { [4] = far }),
			wash(ann, { [8] = Vector3.new(0 / 0, 0, 0) }),
			wash(ann, { [10] = "<b>won</b>" }),
			wash(ann, { [19] = 1e9 }),
			wash(ann, { [20] = "more" }),
			wash(ann, { [21] = buffer.create(3) }),
			wash(ann, { [22] = "foam" }),
			wash(ann, { [22] = buffer.create(20000) }),
			wash(ann, { [23] = "<b>bow</b>" }),
			wash(ann, { [24] = far }),
			wash(ann, { [25] = "more" }),
		}
	do
		ann:up(Wash.REPORT_REMOTE, raw)
		none("a wash no real device sends")
	end
	-- far more than a device ever sends: what is over the limit is dropped
	task.wait(3)
	for _ = 1, 200 do
		Server.send(ann.player, Wash.REPORT_REMOTE, wash(ann))
	end
	task.wait(0.5)
	if #got == 0 or #got > Wash.BURST + 1 then
		fail("a flood of washes was not held back", #got)
	end
	table.clear(got)
	task.wait(3)

	-- Next, the switch off and on, and Exit
	owner:up(Rules.SPECTATE_REMOTE, 812)
	wants("on Next", "Ann false, Bo true")
	ann:up(Wash.REPORT_REMOTE, wash(ann))
	none("the last player's late wash")
	bo:up(Wash.REPORT_REMOTE, wash(bo))
	passed("the next player's wash", bo, "dirty")
	owner:up(Rules.SPECTATE_REMOTE, 812)
	wants("the same player again", "")
	RS:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. Wash.FLAG, false)
	task.wait(0.3)
	wants("the switch goes off", "Bo false")
	bo:up(Wash.REPORT_REMOTE, wash(bo))
	none("the switch is off")
	RS:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. Wash.FLAG, true)
	task.wait(0.3)
	wants("the switch goes on", "Bo true")
	owner:up(Rules.SPECTATE_REMOTE, nil)
	wants("on Exit", "Bo false")
	bo:up(Wash.REPORT_REMOTE, wash(bo))
	none("after Exit")

	-- two others wash at once: Next and Prev go from one to the other, round the end of the list and back, and only
	-- the one on the screen is ever told and passed on
	local cy = hear(join("Cy", 813))
	local three = { [811] = ann, [812] = bo, [813] = cy }
	local last = nil
	for _, id in { 811, 812, 813, 811, 813, 812, 811 } do
		local now = three[id]
		owner:up(Rules.SPECTATE_REMOTE, id)
		local words = { `{now.name} true` }
		if last then
			table.insert(words, `{last.name} false`)
		end
		table.sort(words)
		wants(`on to {now.name}`, table.concat(words, ", "))
		for _, other in three do
			if other ~= now then
				other:up(Wash.REPORT_REMOTE, wash(other))
			end
		end
		none(`the two others wash while {now.name} is watched`)
		now:up(Wash.REPORT_REMOTE, wash(now, { [10] = "claws" }))
		passed(`{now.name}'s wash`, now, "claws")
		last = now
	end
	owner:up(Rules.SPECTATE_REMOTE, nil)
	wants("on Exit from three", "Ann false")
	cy:leave()

	-- the watched player leaves, then the owner does while watching
	owner:up(Rules.SPECTATE_REMOTE, 812)
	wants("watching again", "Bo true")
	bo:leave()
	task.wait(1)
	wants("the watched player left", "")
	owner:up(Rules.SPECTATE_REMOTE, 811)
	wants("on to the next player", "Ann true")
	owner:leave()
	task.wait(1)
	wants("the owner left", "Ann false")
	ann:up(Wash.REPORT_REMOTE, wash(ann))
	none("the owner left")
	ann:leave()
	atLeast("washes", 11)
	atLeast("refusals", 27)
	atLeast("words", 19)
end

return Play
