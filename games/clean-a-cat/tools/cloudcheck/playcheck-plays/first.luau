--!nocheck
-- first (issue 4576): a brand new player on every plot opens the box and washes Suds as fast as the server allows.
-- The first customer must stand at the counter, their cat ready to take, by the time his photo can pay.
local Play = {
	issue = 4576,
	about = "a new player's first customer is there by the time Suds pays, on every plot",
	seconds = 26,
	selftest = {
		{ off = { "firstSooner" }, want = { "the first customer comes too late" } },
	},
}

function Play.run()
	local function new(index)
		local bot = join("New" .. index, 500 + index)
		bot:up("RequestCat")
		task.wait(1)
		bot:up("RequestOpenBox")
		bot:nearTub()
		bot:up("RequestPlaceKitten")
		local from = os.clock()
		if bot.cat == nil or bot.cat.kind ~= SudsRules.NAME then
			fail("Suds is not in the tub", bot.name)
			return
		end
		while os.clock() - from < 60 do
			if
				#services.FigureService.seatedPlaces(bot.player) > 0
				and services.FigureService.standing(bot.player, 1)
				and services.FigureService.counterSettled(bot.player, 1, true)
			then
				break
			end
			task.wait(0.1)
		end
		local seconds = os.clock() - from
		log(
			string.format(
				"plot %d: the first customer is ready %.1f seconds after Suds is in the tub",
				bot:slot(),
				seconds
			)
		)
		count("first customers")
		if seconds > SpaRules.MIN_VISIT_SECONDS then
			fail(
				"the first customer comes too late",
				string.format("plot %d, %.1f seconds", bot:slot(), seconds)
			)
		end
		task.wait(math.max(SpaRules.MIN_VISIT_SECONDS - seconds, 0))
		bot:report("ReportScrubbed")
		for _ = 1, 30 do
			bot:report("ReportBrushStroke")
		end
		bot:report("RequestPhoto")
		task.wait(3)
		if bot.paid == nil then
			fail("Suds's photo never came", bot.name)
		end
		bot:up("RequestCat")
		if bot:carry() ~= CarryRules.DOOR then
			fail("no cat to take as his card closes", bot.name, bot:carry())
		end
		bot:nearCounter(1)
		bot:up("RequestTakeCat", 1)
		if bot:carry() ~= CarryRules.ARMS then
			fail("the first cat cannot be taken at once", bot.name, bot:carry())
		else
			count("cats taken at once")
		end
	end
	local plots = 6
	for index = 1, plots do
		new(index)
	end
	atLeast("first customers", plots)
	atLeast("cats taken at once", plots)
end

return Play
