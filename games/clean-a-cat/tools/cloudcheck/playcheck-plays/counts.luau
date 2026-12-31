--!nocheck
-- counts (issue 5415, switch countQueue): six new players fill a fresh server and rush through the box, their washes and
-- the first quests. Roblox takes 120 counts a minute and 20 more a player: no minute may hold more. Every count the game
-- made must still arrive, each player's funnel steps in order. Three leave in the middle of the rush with counts still
-- waiting: how their visit ended must arrive all the same, and what did not fit is counted as lost.
local Play = {
	issue = 5415,
	about = "a full server of new players stays under Roblox's limit for our counts, and none who stay lose any",
	seconds = 25,
	selftest = {
		{ off = { "countQueue" }, want = { "Roblox would refuse counts" } },
	},
}
local PLAYERS = 6
local EARLY = { [4] = 20, [5] = 45, [6] = 90 } -- who leaves in the rush, and after how many seconds
local ENDS = { "quit_point", "quit_when", "leave_where", "session_end" }
local RUSH = 150 -- seconds they play

function Play.run()
	local Rules = shared("CountQueueRules")
	local Tally = shared("EventTallyRules")
	Server.telemetry = {}
	local asked, arrived = {}, {}
	local function add(to, key)
		to[key] = (to[key] or 0) + 1
	end
	services.Telemetry.onEvent(function(player, name)
		if not Rules.UNREAD[name] then
			add(asked, `{player.Name} {name}`)
		end
	end)
	local times, seen, last, here = {}, 0, {}, {}
	local over = 0
	local function look()
		for i = seen + 1, #Server.telemetry do
			local entry = Server.telemetry[i]
			table.insert(times, os.clock())
			count("counts")
			local funnel, step = string.match(entry.name, "^([%w_]+):(%d+)$")
			if funnel and funnel ~= "economy" then
				local key = `{entry.player.Name} {funnel} {entry.value}`
				if tonumber(step) <= (last[key] or 0) then
					fail("a funnel step out of order", key, step, `after {last[key]}`)
				end
				last[key] = tonumber(step)
			elseif entry.player then
				add(arrived, `{entry.player.Name} {entry.name}`)
			end
		end
		seen = #Server.telemetry
		-- Roblox's own limit, for the most players of the last second
		table.insert(here, #game:GetService("Players"):GetPlayers())
		local most = math.max(here[#here], here[#here - 1] or 0)
		while times[1] and os.clock() - times[1] > 59 do
			table.remove(times, 1)
		end
		over = math.max(over, #times - Rules.limit(most))
	end
	local looking = true
	task.spawn(function()
		while looking do
			look()
			task.wait(0.5)
		end
	end)

	local from = os.clock()
	local function wash(bot)
		bot.paid = nil
		task.wait(16)
		bot:report("ReportScrubbed")
		task.wait(0.6)
		bot:up("ReportStep", "wash_v2", "foamed")
		bot:up("ReportStep", "wash_v2", "rinsed")
		for _ = 1, 30 do
			bot:report("ReportBrushStroke")
		end
		bot:report("RequestPickBow", SpaRules.BOWS[1])
		for _ = 1, 25 do
			bot:report("RequestPhoto")
			task.wait(1)
			if bot.paid then
				count("washes")
				break
			end
		end
		bot:up("ReportStep", "wash_v2", "recap_closed")
	end
	local bots, done = {}, 0
	local function play(index)
		local bot = join("New" .. index, 950 + index)
		bots[index] = bot
		bot:up("ReportStep", "loaded", "phone")
		bot:up("ReportStep", "first_move")
		bot:up("RequestCat")
		task.wait(1)
		bot:up("RequestOpenBox")
		bot:nearTub()
		bot:up("RequestPlaceKitten")
		task.wait(1)
		wash(bot)
		while os.clock() - from < RUSH do
			bot.cat = nil
			for _ = 1, 60 do
				if bot:carry() == CarryRules.ARMS then
					break
				end
				bot:up("RequestCat")
				bot:nearCounter(1)
				bot:up("RequestTakeCat", 1)
				task.wait(1)
			end
			for _ = 1, 20 do
				if bot.cat then
					break
				end
				bot:nearTub()
				bot:up("RequestPlaceCat")
				task.wait(1)
			end
			if bot.cat then
				wash(bot)
			end
			bot:up("RequestHireWorker", "Jo")
			bot:up("RequestBuySupply", SupplyRules.SHAMPOO)
			bot:up("RequestCheckin")
			for _, kind in CrateRules.KINDS do
				if (bot:save().crates[kind] or 0) > 0 then
					bot:up("RequestOpenCrate", kind)
				end
			end
			for _, id in BuildRules.offered(isOn) do
				bot:up("RequestBuild", id)
			end
		end
		done += 1
	end
	for index = 1, PLAYERS do
		local thread = task.spawn(play, index)
		if EARLY[index] then
			task.delay(EARLY[index], function()
				task.cancel(thread)
				bots[index]:leave(index % 2 == 0)
				done += 1
			end)
		end
	end
	while done < PLAYERS do
		task.wait(1)
	end
	task.wait(420) -- the queue empties
	for index = 1, PLAYERS do
		if not EARLY[index] then
			bots[index]:leave(index % 2 == 0)
			task.wait(1)
		end
	end
	task.wait(3)
	looking = false
	look()

	if over > 0 then
		fail("Roblox would refuse counts", `{over} too many in one minute`)
	end
	local missing, lost = 0, 0 -- of those who left in the rush
	for key, n in asked do
		local early = EARLY[tonumber(string.match(key, "^New(%d)"))] ~= nil
		if early then
			missing += n - (arrived[key] or 0)
		elseif arrived[key] ~= n then
			fail("a count never arrived", key, `made {n}, arrived {arrived[key] or 0}`)
		end
	end
	for index = 1, PLAYERS do
		for _, name in ENDS do
			if not arrived[`New{index} {name}`] then
				fail("how a visit ended never arrived", `New{index}`, name)
			end
		end
	end
	for _, entry in Server.store(Tally.STORE) do
		for row, n in entry.counts do
			if string.match(row, "^" .. Rules.LOST) then
				lost += n
				if not string.match(row, "^counts_lost|%l+_[%w_]+|left||$") then
					fail("a lost count does not say what it was", row)
				end
			end
		end
	end
	log(`left in the rush: {missing} events not sent, {lost} counts lost in all`)
	if lost < missing then
		fail("a lost count is not in our store", `{missing} missing, {lost} counted`)
	end
	atLeast("washes", PLAYERS)
	atLeast("counts", 600)
end

return Play
