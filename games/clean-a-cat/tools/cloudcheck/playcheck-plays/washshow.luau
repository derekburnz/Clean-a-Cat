--!nocheck
-- washshow (issue 5237, switch washShow): two players on one server. While one has a cat in the tub everyone can read which
-- cat it is and how far the wash is; the other's stays empty. Bad and late reports change nothing, the bar never goes
-- back, and a wash that is given up or photographed, or the switch going off, clears it.
local Play = {
	issue = 5237,
	about = "the cat a player washes is told to everyone, and only while it is in their tub",
	seconds = 4,
}

function Play.run()
	local Rules = shared("WashShowRules")
	local options = { stations = everyBuild(), expansionUnlocked = true, tools = {} }
	saved(821, options)
	saved(822, table.clone(options))
	local ann, bo = join("Ann", 821), join("Bo", 822)
	local kind = nil
	ann.onEvent = function(event, x)
		if event == "CatReady" then
			kind = x[2]
		end
	end
	local function show(bot)
		local raw = bot:attr(Rules.ATTRIBUTE)
		if raw ~= nil and Rules.read(raw) == nil then
			fail("nobody can read what is shown", raw)
		end
		return Rules.read(raw)
	end
	local function says(when, done, clean, foam)
		local now = show(ann)
		if now == nil then
			fail("the wash is not shown", when)
		elseif now.done ~= done or now.clean ~= clean or now.foam ~= foam then
			fail("the wash shown is not the one told", when, ann:attr(Rules.ATTRIBUTE))
		end
		count("looks")
	end
	local function nothing(when, bot)
		if show(bot or ann) ~= nil then
			fail("a wash is shown with no cat in the tub", when, (bot or ann):attr(Rules.ATTRIBUTE))
		end
		count("looks")
	end
	local function take()
		for _ = 1, 60 do
			ann:up("RequestCat")
			if ann:carry() == "door" then
				break
			end
			task.wait(1.1)
		end
		ann:up(Rules.REMOTE, 9, 4, 0)
		task.wait(0.6)
		nothing("the cat waits at the counter")
		ann:nearCounter(1)
		for _ = 1, 60 do -- the customer walks up and sets the cat down first
			ann:up("RequestTakeCat", 1)
			if ann:carry() == "arms" then
				break
			end
			task.wait(1)
		end
		task.wait(0.6)
		nothing("in the arms")
		ann:nearTub()
		ann:up("RequestPlaceCat")
		task.wait(1)
		local now = show(ann)
		if now == nil or now.asset ~= `CleanACat_Cat_{kind}_Dirty_Sit` then
			fail("not the cat in the tub", kind, ann:attr(Rules.ATTRIBUTE))
		end
		says("just put in", 0, 0, 0)
	end
	take()
	ann:up(Rules.REMOTE, 2, 2, 0)
	says("half the mud off", 2, 2, 0)
	ann:up(Rules.REMOTE, 5, 4, 3)
	says("foam on", 5, 4, 3)
	task.wait(2)
	ann:up(Rules.REMOTE, 1, 0, 1)
	says("a step put back", 5, 4, 1)
	task.wait(2)
	for _, raw in
		{
			{ 21, 0, 0 },
			{ -1, 0, 0 },
			{ 6.5, 0, 0 },
			{ 0 / 0, 4, 4 },
			{ "9", 4, 0 },
			{ 9, 5, 0 },
			{ 9, 4 },
			{},
		}
	do
		ann:up(Rules.REMOTE, table.unpack(raw, 1, 3))
		task.wait(0.5)
		says("a report no real device sends", 5, 4, 1)
	end
	bo:up(Rules.REMOTE, 9, 4, 0)
	task.wait(0.6)
	nothing("the other player has no cat", bo)
	RS:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. Rules.FLAG, false)
	task.wait(0.6)
	nothing("the switch is off")
	RS:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. Rules.FLAG, true)
	task.wait(0.6)
	says("the switch is on again", 0, 0, 0)

	-- washed to the photo: it goes as the photo is taken, and the next cat starts from nothing
	task.wait(8)
	ann:report("ReportScrubbed")
	for _ = 1, 20 do
		ann:report("ReportBrushStroke")
		task.wait(1)
	end
	ann:report("RequestPickBow", shared("SpaRules").BOWS[1])
	task.wait(1)
	ann:up(Rules.REMOTE, 18, 4, 0)
	says("only the photo is left", 18, 4, 0)
	for _ = 1, 10 do
		ann:report("RequestPhoto")
		task.wait(1)
	end
	nothing("the photo is taken")
	take()
	ann:up(Rules.REMOTE, 2, 2, 0)
	says("the next cat, half scrubbed", 2, 2, 0)
	for _ = 1, 10 do
		ann:up("RequestGiveUp", ann.cat and ann.cat.id)
		task.wait(1)
		if show(ann) == nil then
			break
		end
	end
	nothing("the cat is given back")
	bo:leave()
	ann:leave()
	atLeast("looks", 24)
end

return Play
