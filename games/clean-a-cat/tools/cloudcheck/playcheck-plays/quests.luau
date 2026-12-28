--!nocheck
-- quests (issue 4722): Main Quests finished in every way there is, with no device asking for the pay. Each must be paid
-- within half a second of being done, once, and several done before their turn one after another.
local Play = {
	issue = 4722,
	about = "a finished Main Quest is paid at once, with no device asking",
	seconds = 2,
	selftest = {
		{ off = { "mainQuestNow" }, want = { "a finished quest is paid late" } },
	},
}

function Play.run()
	RS:SetAttribute("LiveFlag_questTen", false) -- the list before the ten (the play ten has them)
	local GuideRules = shared("GuideRules")
	local BASE = GuideRules.VARIETY_BASE
	local bots = 0
	local function at(id) -- a player whose current quest is `id`
		for place = BASE + 1, BASE + #GuideRules.VARIETY do
			local step = GuideRules.stepNow(place, isOn)
			if step and step.id == id then
				bots += 1
				saved(700 + bots, { guide = { at = place, count = 0 } })
				return join("Quin" .. bots, 700 + bots), place, step
			end
		end
		return fail("no such quest", id)
	end
	-- seconds until the quest at `place` is paid, 5 at most
	local function paidIn(bot, place)
		local began = os.clock()
		while bot:attr("GuideAt") == place and os.clock() - began < 5 do
			task.wait(0.02)
		end
		return os.clock() - began
	end
	local function finish(id, how)
		local bot, place, step = at(id)
		if bot == nil then
			return
		end
		task.wait(1 + roll())
		if bot:attr("GuideAt") ~= place then
			return fail("the quest was not waiting", id, bot:attr("GuideAt"), place)
		end
		local coins = 0
		local paid = services.GuideService.paid:Connect(function(player)
			coins += if player == bot.player then 1 else 0
		end)
		how(bot, step)
		local took = paidIn(bot, place)
		if took > 0.5 then
			fail("a finished quest is paid late", id, string.format("%.2f s", took))
		end
		task.wait(1)
		if took < 5 and coins ~= 1 then
			fail("a finished quest is not paid once", id, coins)
		end
		paid:Disconnect()
		count("quests")
		bot:leave()
	end
	finish("hireJo", function(bot)
		Server.send(bot.player, "RequestHireWorker", "Jo")
		task.wait(0.05)
	end)
	finish(GuideRules.stepNow(BASE + 1, isOn).id, function(bot, step) -- a count: helpers' and the player's own washes both come this way
		bot:save().guide.count = step.goal - 1
		services.SpaService.washed:Fire(bot.player, {})
	end)
	-- three done before their turn: paid one after another, none twice
	local bot, first = at("sponge2")
	if bot then
		local save, due, ids = bot:save(), 0, {}
		for place = first, first + 2 do
			local step = GuideRules.stepNow(place, isOn)
			due += step.coins
			table.insert(ids, step.id)
			if step.build then
				save.stations[step.build] = true
			end
		end
		if table.concat(ids, ",") ~= "sponge2,secondTub,checkin" then
			fail("the quests moved: pick three others for this check", table.concat(ids, ","))
		end
		save.checkin = save.checkin or {}
		save.checkin.lastDay = 1
		local paid = 0
		local hook = services.GuideService.paid:Connect(function(player)
			paid += if player == bot.player then 1 else 0
		end)
		local before = save.coins
		save.tools.BubbleSoap = true
		task.wait(1.2)
		hook:Disconnect()
		count("quests")
		if paid ~= 3 or bot:attr("GuideAt") ~= first + 3 or save.coins - before < due then
			fail("a finished quest is paid late", "three at once", paid, save.coins - before, due)
		end
	end
	atLeast("quests", 3)
end

return Play
