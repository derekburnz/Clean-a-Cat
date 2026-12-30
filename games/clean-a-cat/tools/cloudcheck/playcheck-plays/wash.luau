--!nocheck
-- wash: one player takes, washes, gives up, puts back and photographs cats at every speed, readying supplies and
-- buying tools in between. Every wash must end and pay, the recap must add up to the pay and name the cat washed, and
-- the time stars must fit the time this cat was in the tub by the player's own watch.
local Play = {
	issue = 4457,
	about = "washes at any speed, given up, put back and photographed: every one ends, pays and is told right",
	seconds = 29,
	minutes = { quick = 10, full = 25 },
	selftest = {
		{
			off = { "photoSure", "washOwn" },
			want = { "a finished wash never paid", "the time stars do not fit" },
		},
	},
}

function Play.run()
	local DirtRules, FiveStarRules = shared("DirtRules"), shared("FiveStarRules")
	local RecapRules, SpecialRules = shared("RecapRules"), shared("SpecialRules")
	saved(
		101,
		{
			stations = everyBuild(),
			expansionUnlocked = true,
			asks = { [SpecialRules.FIRST_DONE] = true },
			tools = {},
		}
	)
	local bot = join("Ann", 101)
	local line = {}
	local tub = nil -- the cat in the tub: { id, kind, at, needs }
	local arms = nil -- the kind last taken up
	local since = {} -- kind -> when it first went into the tub, for a cat given up and taken again (it keeps its clock)
	local twin = {} -- kind -> true: one given up and another of its kind waited at once, so which clock runs is not known
	local function twins()
		for kind in since do
			local first = table.find(line, kind)
			if first and table.find(line, kind, first + 1) then
				twin[kind] = true
			end
		end
	end
	bot.onEvent = function(event, x)
		if event == "CustomerQueue" then
			line = x[1]
			twins()
		elseif event == "CatReady" then
			if tub == nil or tub.id ~= x[1] then
				tub = { id = x[1], kind = x[2], at = since[x[2]] or os.clock(), needs = x[3] }
				did("in the tub", x[1], x[2])
			end
			if arms and arms ~= x[2] then
				fail("another cat went into the tub", `{arms} in the arms, {x[2]} in the tub`)
			end
		elseif event == "PhotoPaid" then
			count("paid")
			did("paid", x[2])
			local recap = RecapRules.clean(x[4])
			if recap == nil then
				if x[4] ~= nil then
					fail("the recap is one the screen refuses", x[1])
				end
				return
			end
			if RecapRules.total(recap) ~= x[2] then
				fail("the recap does not add up to the pay", RecapRules.total(recap), x[2])
			end
			if tub == nil or tub.id ~= x[1] then
				return
			end
			if recap.cat ~= tub.kind then
				fail("the recap shows another cat", tub.kind, recap.cat)
			end
			local steps = DirtRules.timedSteps(tub.needs, isOn("foamSplit"))
			local seconds = math.max((tub.styledAt or os.clock()) - tub.at, 0)
			local got = FiveStarRules.unpack(recap.earned)
			-- faster than a second a step is no real wash; the server counts those its own way
			if got and seconds >= steps and not twin[tub.kind] then
				local want = FiveStarRules.earned(math.max(seconds, 2 * steps), steps, 1)
				for star = 2, 3 do -- the two time stars
					if want[star] ~= got[star] then
						fail(
							"the time stars do not fit the time in the tub",
							string.format("%s, %.1f seconds, %d steps", tub.kind, seconds, steps),
							`star {star} is {got[star]}, not {want[star]}`
						)
						break
					end
				end
			end
		elseif event == "CustomerLeft" then
			since[x[2]] = nil
		elseif event == "CatGaveUp" then -- the customer waits on with the cat, or (x[3]) has gone with it
			if tub and tub.id == x[1] then
				since[tub.kind] = if x[3] == true then nil else tub.at
				twins()
			end
		end
	end
	bot:up("RequestCat")
	local idle, ends = 0, os.clock() + options.minutes * 60
	while os.clock() < ends do
		local odd = roll()
		if odd < 0.08 then
			bot:up("RequestReadySupply", pick(SupplyRules.ITEMS), roll() < 0.7)
		elseif odd < 0.12 then
			bot:up("RequestBuySupply", pick(SupplyRules.ITEMS))
		elseif odd < 0.14 then
			bot:up("RequestBuyTool", pick(ToolRules.IDS))
		elseif odd < 0.17 then
			bot:up("RequestPickCustomer", 1 + math.floor(roll() * 5))
		elseif odd < 0.19 then
			bot:up("RequestCatBack")
		end
		local carry = bot:carry()
		if carry == "door" then
			local place = if roll() < 0.5 then 1 else 1 + math.floor(roll() * math.max(#line, 1))
			bot:nearCounter(place)
			bot:up("RequestTakeCat", place)
			if bot:carry() == "arms" then
				count("taken")
				idle, tub = 0, nil
				arms = bot:attr("CarryKind")
				did("took", place, arms)
				if roll() < 0.5 then -- half of them go straight on: a wash quicker than the shortest visit
					task.wait(roll() * 4)
				end
				if roll() < 0.15 then
					did("put back")
					count("put back")
					bot:up("RequestCatBack")
					task.wait(2)
				end
			else
				idle += 1
				task.wait(0.6)
			end
		elseif carry == "arms" then
			bot:nearTub()
			bot:up("RequestPlaceCat")
			task.wait(1)
		elseif bot.cat and tub and not tub.done then
			idle = 0
			local mine = tub
			local steps = DirtRules.timedSteps(mine.needs, isOn("foamSplit"))
			local pace = pick({ 1, 1, 1, 2, 4, 10 }) -- seconds a step
			local stopAt = if roll() < 0.3 then math.floor(roll() * 4) else 9 -- give up after this many steps
			task.wait(pace * math.max(steps - 1, 0) + 0.6)
			if stopAt > 0 then
				bot:report("ReportScrubbed")
			end
			if stopAt > 1 then
				for _ = 1, bot.cat.strokes + 2 do
					if bot.stage and bot.stage.name == "fluffed" and bot.stage.id == mine.id then
						break
					end
					bot:report("ReportBrushStroke")
					task.wait(pace / bot.cat.strokes + 0.05)
				end
			end
			if stopAt > 2 then
				bot:report("RequestPickBow", pick(SpaRules.BOWS))
				mine.styledAt = os.clock() - 0.1
			end
			if stopAt < 9 then
				did("give up after", stopAt)
				count("given up")
				bot:up("RequestGiveUp", mine.id)
				if bot:carry() == nil and tub == mine then
					task.wait(2.2) -- it is asked for once in 2 seconds at most
					bot:up("RequestGiveUp", mine.id)
				end
				if bot:carry() == nil and tub == mine then
					fail("Give up did nothing", bot.stage and bot.stage.name)
				end
			else
				did("photo", mine.kind)
				bot.paid = nil
				for _ = 1, 25 do
					bot:report("RequestPhoto")
					if bot.paid then
						break
					end
					task.wait(1)
				end
				if bot.paid == nil then
					fail(
						"a finished wash never paid",
						mine.kind,
						`stage {bot.stage and bot.stage.name}`
					)
				end
				mine.done = true
				since[mine.kind] = nil
				if table.find(line, mine.kind) == nil then
					twin[mine.kind] = nil
				end
				arms = nil
				task.wait(roll() * 3)
			end
			tub, bot.cat = nil, nil
			bot:up("RequestCat")
		else
			idle += 1
			task.wait(1.1)
			bot:up("RequestCat")
		end
		if idle > 60 then
			fail("no cat to be had for a minute", `carry {carry}, {#line} in line`)
			idle = 0
		end
	end
	atLeast("paid", options.minutes / 2)
	atLeast("given up", 2)
end

return Play
