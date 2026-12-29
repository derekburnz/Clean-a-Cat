--!nocheck
-- funnel (issue 4601): a brand new player from the box to the first shampoo wash, and what onboarding_v4 sent for it. The
-- player washes a second cat before hiring: helper_hired must wait for the hire, then the wash's steps go out with it.
local Play = {
	issue = 4601,
	about = "what onboarding_v4 sends for a new player: each step once, in order, when it is done",
	seconds = 2,
	selftest = {
		{ off = { "quitWhen" }, want = { "quit_when does not say where the player left" } },
	},
}
local QUIT_WAIT = 12 -- the first visit's halves are forgotten by then (QuitWhenRules.WAIT)

function Play.run()
	RS:SetAttribute("LiveFlag_questTen", false) -- the list before the ten (the play ten has them)
	local Rules = shared("OnboardingV4Rules")
	Server.telemetry = {}
	local function sent()
		local steps, old = {}, 0
		for _, entry in Server.telemetry do
			local funnel, step = string.match(entry.name, "^(onboarding_v%d):(%d+)$")
			if funnel == "onboarding_v4" then
				table.insert(steps, tonumber(step))
			elseif funnel then
				old += 1
			end
		end
		return steps, old
	end
	local function expectAt(name, when)
		task.wait(1.3)
		local steps, old = sent()
		count("looks")
		for index, step in steps do
			if index ~= step then
				fail("a step came twice or out of order", when, step)
			end
		end
		local at = Rules.name(#steps) or "none"
		if at ~= name then
			fail("the funnel stands somewhere else", when, `at {at}, not {name}`)
		end
		if old > 0 then
			fail("onboarding_v3 sent too", when, old)
		end
	end

	local bot = join("Fay", 501) -- no save yet
	local function report(...)
		bot:up("ReportStep", ...)
		task.wait(0.5)
	end
	local function wash()
		task.wait(3)
		bot:report("ReportScrubbed")
		task.wait(1)
		report("wash_v2", "foamed")
		report("wash_v2", "rinsed")
		task.wait(4)
		for _ = 1, bot.cat.strokes + 4 do
			if bot.stage and bot.stage.name == "fluffed" and bot.stage.id == bot.cat.id then
				break
			end
			bot:report("ReportBrushStroke")
			task.wait(0.4)
		end
		task.wait(1)
		bot:report("RequestPickBow", pick(SpaRules.BOWS))
		bot.paid = nil
		for _ = 1, 25 do
			task.wait(1)
			bot:report("RequestPhoto")
			if bot.paid then
				return
			end
		end
		fail("a finished wash never paid", bot.stage and bot.stage.name)
	end
	local function take()
		bot.cat = nil
		for _ = 1, 60 do
			if bot:carry() == "arms" then
				break
			end
			bot:up("RequestCat")
			bot:nearCounter(1)
			bot:up("RequestTakeCat", 1)
			task.wait(1)
		end
	end
	local function place()
		for _ = 1, 20 do
			if bot.cat then
				return
			end
			bot:nearTub()
			bot:up("RequestPlaceCat")
			task.wait(1)
		end
		fail("no cat went into the tub")
	end

	report("loaded", "phone")
	report("box_landed")
	expectAt("box_landed", "the box is down")
	bot:up("RequestOpenBox")
	for _ = 1, 20 do
		if bot.cat then
			break
		end
		bot:nearTub()
		bot:up("RequestPlaceKitten")
		task.wait(1)
	end
	wash()
	report("wash_v2", "recap_closed")
	take()
	place()
	expectAt("cat_in_tub", "the first customer's cat is in the tub")
	wash()
	expectAt("first_coins", "the first wash is paid")
	report("wash_v2", "recap_closed")
	task.wait(3)
	task.spawn(
		function() -- as MainQuestPayController does (mainQuestPays): each quest is paid as soon as it is done
			while not bot.gone do
				bot:up("RequestGuideClaim")
				task.wait(0.5)
			end
		end
	)
	expectAt("first_quest_paid", "the first recap is closed")

	take()
	place()
	wash()
	report("wash_v2", "recap_closed")
	expectAt("first_quest_paid", "a second cat washed, nobody hired")
	report("path_window", "nonsense")
	report("path_window", "Helpers")
	expectAt("helpers_opened", "the Helpers window opened")
	bot:save().coins = 0
	bot:up("RequestHireWorker", "Jo")
	expectAt("hire_tapped", "Hire tapped with too few coins")
	bot:save().coins = 5000
	task.wait(1)
	bot:up("RequestHireWorker", "Jo")
	expectAt("cat2_recap_closed", "Jo hired, the second cat done before")
	report("path_window", "PlayGifts")
	expectAt("play_gifts_opened", "the gifts opened")
	bot:leave()
	task.wait(3)
	local left = false
	for _, entry in Server.telemetry do
		left = left or entry.name == "quit_point" and entry.value == 40
	end
	if not left then
		fail("quit_point does not name the last step")
	end
	-- (quitWhen, issue 5114) the same leave with its minutes and what Fay did, once; a second visit sends none
	local function quits()
		local out = {}
		for _, entry in Server.telemetry do
			if entry.name == "quit_when" then
				local fields = entry.fields or {}
				table.insert(
					out,
					`{fields.CustomField01} {fields.CustomField02} {fields.CustomField03}`
				)
			end
		end
		return out
	end
	local said = quits()
	if #said ~= 1 or not string.match(said[1], "^play_gifts_opened first_%d+_%d+m %a+$") then
		fail("quit_when does not say where the player left", table.concat(said, ", "))
	end
	task.wait(QUIT_WAIT)
	local again = join("Fay", 501)
	task.wait(3)
	again:leave()
	task.wait(3)
	if #quits() ~= 1 then
		fail("quit_when came for a later session")
	end
	atLeast("looks", 9)
end

return Play
