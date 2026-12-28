--!nocheck
-- town: several players come, play anything and leave at any moment, some with their spa closed to visitors. No two on
-- one plot, every plot as it was once its owner has left, nobody left standing in a closed spa, what each player
-- left with is what they come back to, and each leave says where the player stood (leave_where, issue 4763).
local Play = {
	issue = 4457,
	about = "players come, play anything and leave at any moment: plots, closed spas and saves stay right",
	seconds = 57,
	minutes = { quick = 1.5, full = 6 },
	shadows = true,
	selftest = {
		{ off = { "closedAll" }, want = { "a stranger stays" } },
		{ off = { "visitSpas" }, want = { "a visitor is left in a spa" } },
	},
}

function Play.run()
	local TownStallRules, PatternLookRules = shared("TownStallRules"), shared("PatternLookRules")
	task.wait(5)
	local empty = {}
	do -- one player first: some things are made once, with the first owner
		saved(900, { stations = everyBuild() })
		local first = join("First", 900)
		task.wait(4)
		first:leave()
		task.wait(12)
	end
	local SLOTS = options.players + 1
	for slot = 1, SLOTS do
		empty[slot] = look(SpaLayout.plotModel(slot))
	end
	local bots, stop = {}, false
	local acts = {
		function(bot)
			bot:up("RequestBuild", pick(BuildRules.IDS))
		end,
		function(bot)
			for id in bot:save().readyBuilds or {} do
				bot:up("RequestCollectBuild", id)
			end
		end,
		function(bot)
			bot:up("RequestHireWorker", pick(WorkerRules.IDS))
		end,
		function(bot)
			bot:up("RequestOpenCrate", pick(CrateRules.KINDS))
		end,
		function(bot)
			bot:up("OpenAllCrates")
		end,
		function(bot)
			bot:up("RequestPatternLook", pick(PatternLookRules.IDS))
		end,
		function(bot)
			bot:up("TownTravel", pick({ "Home", "Spa1", "Spa2", "Spa3", "Stall", "EventBooth" }))
		end,
		function(bot)
			bot:up("RequestPlayGift")
			bot:up("RequestCheckin")
			bot:up("RequestGuideClaim")
		end,
		function(bot)
			bot:up("RequestBuySupply", pick(SupplyRules.ITEMS))
			bot:up("RequestReadySupply", pick(SupplyRules.ITEMS), true)
		end,
		function(bot)
			bot:up("RequestGiveUp", bot.cat and bot.cat.id)
			bot:up("RequestCatBack")
		end,
		function(bot)
			local other = pick(bots)
			if other and other ~= bot and not other.gone and other:slot() then
				bot:near(SpaLayout.tubSpot(other.player).Position)
				bot:up("RequestFriendWash")
			end
		end,
		function(bot) -- a cat into the arms or the tub, and left there
			if bot:carry() == "door" then
				bot:nearCounter(1)
				bot:up("RequestTakeCat", 1)
			elseif bot:carry() == "arms" then
				bot:nearTub()
				bot:up("RequestPlaceCat")
			else
				bot:up("RequestCat")
			end
		end,
	}
	local function live(n)
		local id = 100 + n
		local stations = {}
		for one in everyBuild() do
			if roll() < 0.6 then
				stations[one] = true
			end
		end
		saved(id, { stations = stations, coins = 500000, crates = { [CrateRules.KINDS[1]] = 5 } })
		local coins = nil
		while not stop do
			local bot = join("P" .. n, id)
			table.insert(bots, bot)
			count("joined")
			if coins and bot:save() and bot:save().coins < coins then
				fail("coins gone since the last visit", bot.name, coins, bot:save().coins)
			end
			local ends = os.clock() + pick({ 2, 15, 40, 80 }) + roll() * 10
			while os.clock() < ends and not stop do
				if bot:save() then
					pick(acts)(bot)
					count("acts")
				end
				task.wait(roll())
			end
			coins = bot:save() and bot:save().coins
			table.remove(bots, table.find(bots, bot))
			bot:leave(roll() < 0.5)
			task.wait(pick({ 1, 3, 8 }))
		end
	end
	for n = 1, options.players do
		task.spawn(live, n)
		task.wait(roll() * 4)
	end
	local ends = os.clock() + options.minutes * 60
	while os.clock() < ends do
		task.wait(1)
		if math.floor(os.clock()) % 30 == 0 then
			log(
				`{math.floor(ends - os.clock())} s of the game to go, {counts.joined} joined, {counts.acts} acts`
			)
		end
		local owner = {}
		for _, bot in bots do
			local slot = bot:slot()
			if slot and owner[slot] then
				fail("two players on one plot", slot, owner[slot], bot.name)
			end
			if slot then
				owner[slot] = bot.name
			end
		end
	end
	stop = true
	task.wait(30)
	for slot = 1, SLOTS do
		local left = change(empty[slot], look(SpaLayout.plotModel(slot)))
		if #left > 0 then
			fail(
				"a plot is not as it was before its owner came",
				`plot {slot}`,
				`{#left} differences`,
				left[1],
				left[2]
			)
		end
	end

	-- a closed spa: a stranger put at every place in it must be out on the pavement a moment later
	saved(301, { stations = everyBuild(), expansionUnlocked = true, visiting = false })
	local owner = join("Owner", 301)
	saved(302, {})
	local visitor = join("Visitor", 302)
	local plot = SpaLayout.plotModel(owner:slot())
	local root = visitor.player.Character.HumanoidRootPart
	for _, spot in
		{
			"SpotTub",
			"SpotQueue1",
			"SpotBuilder",
			"SpotHotelDesk",
			"SpotWorkerJo",
			"SpotWorkerLou",
			"SpotWaitSeats1",
		}
	do
		local ok, at = pcall(function()
			return SpaLayout.spot(spot, owner.player).Position
		end)
		local there = plot:FindFirstChild(spot, true)
		if ok and there then
			visitor:near(at)
			task.wait(1)
			count("kept out")
			if (root.Position - at).Magnitude < 5 then
				fail("a stranger stays in a spa closed to visitors", spot)
			end
		end
	end

	-- (visitSpas, issue 4692) an open spa: a stranger may stand anywhere in it, nothing they ask for there changes the
	-- owner's spa, and they are out on the pavement a moment after the owner leaves the game
	saved(
		303,
		{ stations = everyBuild(), expansionUnlocked = true, crates = { [CrateRules.KINDS[1]] = 3 } }
	)
	local host = join("Host", 303)
	saved(304, {})
	local guest = join("Guest", 304)
	local body = guest.player.Character.HumanoidRootPart
	local home = SpaLayout.slotFrame(host:slot())
	local hotel = SpaLayout.station(shared("HotelRules").AREA_NAME, host.player)
	local places = {
		tub = SpaLayout.tubSpot(host.player).Position,
		counter = SpaLayout.spot("SpotCounter1", host.player).Position,
		hotel = if hotel then hotel:GetBoundingBox().Position else nil,
	}
	local function plain(value)
		if type(value) ~= "table" then
			return tostring(value)
		end
		local out = {}
		for key, one in value do
			table.insert(out, `{key}={plain(one)}`)
		end
		table.sort(out)
		return "{" .. table.concat(out, " ") .. "}"
	end
	local function waiting()
		return #services.SpaService.lineForWorkers(host.player)
	end
	local function kept()
		local save = host:save()
		local out = { `carry={host:carry()}` }
		for _, key in
			{ "stations", "crates", "pets", "tools", "workers", "expansionUnlocked", "visiting" }
		do
			table.insert(out, `{key}={plain(save[key])}`)
		end
		return table.concat(out, " ")
	end
	host:up("RequestCat") -- both have a cat at their own door, so a take is refused for where the guest stands
	guest:up("RequestCat")
	for _ = 1, 90 do -- cats on the counter, or there is nothing to take
		if waiting() >= 2 then
			break
		end
		task.wait(1)
	end
	if waiting() < 2 then
		fail("the check did too little", "no cats waited in the open spa", waiting())
	end
	for name, at in places do
		guest:near(at)
		task.wait(1)
		count("looked around")
		if (body.Position - at).Magnitude > 5 then
			fail("a visitor is put out of an open spa", name)
		end
		local coins, before, line = host:save().coins, kept(), waiting()
		guest:up("RequestTakeCat", 1)
		guest:up("RequestPlaceCat")
		guest:up("RequestCatBack")
		guest:up("RequestOpenCrate", CrateRules.KINDS[1])
		guest:up("RequestHireWorker", WorkerRules.IDS[1])
		guest:up("RequestBuild", BuildRules.offered(isOn)[1])
		guest:up("RequestVisiting", false)
		guest:up("RequestFriendWash")
		if kept() ~= before or host:save().coins < coins or waiting() < line then
			fail("a visitor changed the owner's spa", name, before, kept(), line, waiting())
		end
		if guest:carry() ~= "door" then
			fail("a visitor took a cat in another player's spa", name, guest:carry())
		end
	end
	for name, at in places do
		if host.gone then -- the next owner of a plot, the same stranger in another place
			host = join("Host", 303)
			if SpaLayout.slotFrame(host:slot()) ~= home then
				fail("the owner came back to another plot", name)
				break
			end
		end
		guest:near(at)
		task.wait(1)
		host:leave(false)
		task.wait(1)
		count("put out")
		local there = home:PointToObjectSpace(body.Position)
		if shared("VisitRules").inside(there, true, true) then
			fail("a visitor is left in a spa whose owner went", name, tostring(there))
		end
	end
	guest:leave(false)
	task.wait(5)

	-- (leaveWhere, issue 4763) one leave_where a leave, with the place the player stood at and how long they were far
	local LeaveWhereRules = shared("LeaveWhereRules")
	if isOn(LeaveWhereRules.FLAG) then
		local function leaves(player)
			local found = {}
			for _, entry in Server.telemetry do
				if entry.name == LeaveWhereRules.EVENT and entry.player == player then
					table.insert(found, entry)
				end
			end
			return found
		end
		local fountain = SpaLayout.RING_CENTRE
		local function hall(bot)
			local hotel = SpaLayout.station(shared("HotelRules").AREA_NAME, bot.player)
			return if hotel then hotel:GetBoundingBox().Position else nil
		end
		local walks = {
			{
				"own_spa",
				"home",
				3,
				function(bot)
					return SpaLayout.tubSpot(bot.player).Position
				end,
			},
			{ "hotel", "home", 3, hall },
			{
				"town",
				"far_under_1m",
				5,
				function()
					return fountain
				end,
			},
			{
				"town",
				"far_over_1m",
				70,
				function()
					return fountain
				end,
			},
			{
				"other_spa",
				"far_under_1m",
				5,
				function()
					return SpaLayout.slotFrame(owner:slot()).Position
				end,
			},
		}
		for n, walk in walks do
			local place, howFar, stay, at = table.unpack(walk)
			saved(310 + n, { stations = everyBuild(), expansionUnlocked = true })
			local bot = join("Leaver" .. n, 310 + n)
			local spot = at(bot)
			if spot == nil then
				fail("no place to leave from", place)
				continue
			end
			for _ = 1, stay do -- again each second: a closed spa puts a stranger out
				bot:near(spot)
				task.wait(1)
			end
			bot:leave(n % 2 == 0)
			task.wait(5)
			local sent = leaves(bot.player)
			local one = sent[1]
			local fields = one and one.fields or {}
			count("leaves")
			if #sent ~= 1 or fields.CustomField01 ~= place or fields.CustomField02 ~= howFar then
				fail(
					"a leave says the wrong place",
					`{#sent} events`,
					`{fields.CustomField01} {fields.CustomField02} {fields.CustomField03}`,
					`wanted {place} {howFar}`
				)
			elseif (howFar == "home") ~= (one.value == 0) then
				fail("a leave counts the wrong seconds away", place, one.value)
			end
		end
		atLeast("leaves", 5)
	end
	atLeast("joined", options.players * 2)
	atLeast("acts", options.minutes * 60)
	atLeast("kept out", 3)
	for _, kick in Server.kicks do
		if not string.find(kick.why or "", "town is full", 1, true) then
			fail("a player was sent off", kick.why)
		end
	end
end

return Play
