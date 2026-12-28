--!nocheck
-- builds: (switch buildInstant, issue 4733) bought is built. A save with one build running and one waiting for its tap
-- gets both at the join, once and for nothing more, with one line and no scenes; builds bought in a row are all built and
-- paid once each, with one finish scene each; and no builder, toolbox or building site stands in the spa at any time.
local Play = {
	issue = 4733,
	about = "bought is built at once, paid once, with one finish scene and no builder or building site",
	seconds = 14,
	shadows = true,
}

function Play.run()
	if not BuildRules.allNow(isOn) then
		return
	end
	local ends = os.time() + 3600
	saved(701, {
		coins = 500000,
		expansionUnlocked = true,
		stations = { SecondTub = true, SpaTier2 = true }, -- the second Spa Level opens several builds at once
		builds = { station = { item = "Counter1", endsAt = ends } },
		readyBuilds = { WaitSeats1 = os.time() - 60 },
	})
	local scenes, lines = {}, {}
	local function listen(bot)
		scenes, lines = {}, {}
		bot.onEvent = function(event, x)
			if event == "BuildFinished" then
				table.insert(scenes, x[1])
			elseif
				event == "Notice"
				and string.find(tostring(x[1]) .. tostring(x[2]), "ready!", 1, true)
			then
				table.insert(lines, tostring(x[1]))
			end
		end
	end
	-- a builder, his toolbox or a piece of the back door's building site in the plot
	local function site(bot)
		for _, d in SpaLayout.plotModel(bot:slot()):GetDescendants() do
			if
				d.Name == "Builder"
				or d.Name == "Toolbox"
				or string.find(d.Name, "BackDoorLocked_Decor", 1, true)
				or string.find(d.Name, "BackDoorBuilding", 1, true)
			then
				return d:GetFullName()
			end
		end
		return nil
	end
	local function clear(bot, when)
		local found = site(bot)
		if found then
			fail("a builder or a building site stands", when, found)
		end
	end
	-- the join's own events come before join() returns, so the listener is set from the first one on
	local was = Bot.got
	function Bot:got(event, ...)
		if self.onEvent == nil then
			listen(self)
		end
		return was(self, event, ...)
	end
	local bot = join("Ann", 701)
	task.wait(3)
	local save = bot:save()
	for _, id in { "Counter1", "WaitSeats1" } do
		if save.stations[id] then
			count("finished at the join")
		else
			fail("a build from before the switch was not finished at the join", id)
		end
	end
	if next(save.builds) ~= nil or save.readyBuilds ~= nil then
		fail("a build still runs or waits after the join", next(save.builds), save.readyBuilds)
	end
	if save.coins ~= 500000 then
		fail("a build paid before the switch cost or paid coins at the join", save.coins - 500000)
	end
	if #scenes > 0 then
		fail("a build from before the switch played a scene at the join", table.concat(scenes, " "))
	end
	if #lines ~= 1 then
		fail("the join did not say once that the builds are ready", #lines)
	end
	clear(bot, "after the join")
	bot:leave()
	task.wait(3)
	bot = join("Ann", 701)
	task.wait(3)
	save = bot:save()
	if #scenes + #lines > 0 or save.coins ~= 500000 then
		fail("the second join finished the builds again", #scenes, #lines, save.coins)
	end
	-- three builds as fast as a player can tap, each tapped twice
	local ids = {}
	for _, id in BuildRules.offered(isOn) do
		if
			#ids < 3
			and BuildRules.canStart(
				{ coins = save.coins, stations = save.stations, builds = {} },
				id,
				isOn,
				1
			)
		then
			table.insert(ids, id)
		end
	end
	local cost, coins = 0, save.coins
	listen(bot)
	for _, id in ids do
		cost += BuildRules.item(id, isOn).price
		Server.send(bot.player, "RequestBuild", id)
		task.wait(0.05)
		clear(bot, `as {id} is bought`)
	end
	task.wait(1.2)
	for _, id in ids do
		bot:up("RequestBuild", id)
		task.wait(0.5)
		if not save.stations[id] then
			fail("a build bought right after another did not stand", id)
		else
			count("bought in a row")
		end
	end
	if coins - save.coins ~= cost then
		fail("three builds in a row did not cost their prices once", coins - save.coins, cost)
	end
	if table.concat(scenes, " ") ~= table.concat(ids, " ") then
		fail("the finish scenes asked for are not the builds bought", table.concat(scenes, " "))
	end
	-- too few coins: refused, nothing taken
	save.coins = 1
	listen(bot)
	bot:up("RequestBuild", "FishTank")
	if save.stations.FishTank or save.coins ~= 1 or #scenes > 0 then
		fail("a build was bought without the coins", save.coins)
	end
	clear(bot, "at the end")
	atLeast("finished at the join", 2)
	atLeast("bought in a row", 3)
end

return Play
