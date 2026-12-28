--!nocheck
-- visitors (issues 4703 and 4691, switches moreSpecials and bombQuiet): a far save and a new one wash cat after cat for
-- 16 minutes (22 with --full). A special visitor must come 2 to 4 minutes after the far save's join (the new save's scripted one at 4:00
-- of play), then 5 to 8 minutes after the last one was served. The far save also uses up three Catnip Bubble Bombs:
-- each brings a Rare or better cat, and none shows a pop-up.
local Play = {
	issue = 4703,
	about = "how often a special visitor comes, and a used Catnip Bubble Bomb brings its cat with no pop-up (4691)",
	seconds = 25,
	minutes = { quick = 16, full = 22 },
	selftest = {
		{
			off = { "moreSpecials", "bombQuiet" },
			want = { "a special visitor comes too late", "a used bomb shows a pop-up" },
		},
	},
}

function Play.run()
	local CatRules, DirtRules = shared("CatRules"), shared("DirtRules")
	local SpecialRules = shared("SpecialRules")
	local BOMB = SupplyRules.BOMB
	local SLACK = 60 -- seconds a visitor who is due may wait for a free place in the line
	saved(801, {
		stations = everyBuild(),
		expansionUnlocked = true,
		asks = { [SpecialRules.FIRST_DONE] = true },
		supplies = { [BOMB] = 3 },
	})
	saved(802, { stars = 5, playSeconds = 60, coins = 50 })
	local ends = os.clock() + options.minutes * 60
	local running = 0
	local function serve(name, id, first)
		running += 1
		local bot = join(name, id)
		local line, bombs = {}, nil
		local from, here, met = os.clock(), nil, 0 -- since the join or the last visitor, the visitor here now
		local least, most = first[1], first[2]
		local function gone()
			here, from = nil, os.clock()
			least, most = 5 * 60, 8 * 60
		end
		bot.onEvent = function(event, x)
			if event == "CustomerQueue" then
				local before = {}
				for _, kind in line do
					before[kind] = (before[kind] or 0) + 1
				end
				line = x[1]
				local rare = false
				for _, kind in line do
					before[kind] = (before[kind] or 0) - 1
					if before[kind] < 0 and CatRules.rank(CatRules.rarityOf(kind) or "Common") >= 3 then
						rare = true
					end
					if here == nil and CatRules.isSpecial(kind) then
						here = kind
						met += 1
						local waited = os.clock() - from
						count(`visitors of {name}`)
						did(name, "visitor", met, table.concat(line, " "))
						log(string.format("%s: visitor %d after %.0f seconds", name, met, waited))
						if waited > most + SLACK then
							fail("a special visitor comes too late", name, met, math.floor(waited))
						elseif waited < least - 2 then
							fail("a special visitor comes too soon", name, met, math.floor(waited))
						end
					end
				end
				local save = bot:save()
				local held = if save then SupplyRules.count(save.supplies, BOMB) else 0
				if bombs and held < bombs then
					count("bombs used")
					if not rare then
						fail("a bomb brought no rare cat", table.concat(line, " "))
					end
				end
				bombs = held
			elseif event == "PhotoPaid" and here and bot.cat and bot.cat.kind == here then
				gone()
			elseif event == "CustomerLeft" and x[2] == here then
				gone()
			end
		end
		bot:up("RequestCat")
		if SupplyRules.count(bot:save().supplies, BOMB) > 0 then
			bot:up("RequestReadySupply", BOMB, true)
		end
		while os.clock() < ends do
			local carry = bot:carry()
			if carry == "door" then
				local place = 1
				for at, kind in line do -- the visitor's cat before any other
					if kind == here then
						place = at
					end
				end
				bot:nearCounter(place)
				bot:up("RequestTakeCat", place)
				task.wait(0.6)
			elseif carry == "arms" then
				bot.cat = nil
				bot:nearTub()
				bot:up("RequestPlaceCat")
				task.wait(1)
			elseif bot.cat then
				local cat = bot.cat
				task.wait(3 * DirtRules.timedSteps(cat.needs or {}, isOn("foamSplit")))
				bot:report("ReportScrubbed")
				for _ = 1, (cat.strokes or 6) + 2 do
					bot:report("ReportBrushStroke")
				end
				bot:report("RequestPickBow", SpaRules.BOWS[1])
				bot.paid = nil
				for _ = 1, 25 do
					bot:report("RequestPhoto")
					if bot.paid then
						count("paid")
						break
					end
					task.wait(1)
				end
				bot.cat = nil
				bot:up("RequestCat")
			else
				task.wait(1.1)
				bot:up("RequestCat")
			end
		end
		for _, words in bot.notices do
			if string.find(tostring(words), "on the way", 1, true) then
				fail("a used bomb shows a pop-up", words)
			end
		end
		running -= 1
	end
	task.spawn(serve, "Far", 801, { 2 * 60, 4 * 60 })
	task.spawn(serve, "New", 802, { 3 * 60, 3 * 60 })
	repeat
		task.wait(1)
	until running == 0
	atLeast("visitors of Far", 2)
	atLeast("visitors of New", 2)
	atLeast("bombs used", 3)
	atLeast("paid", 40)
end

return Play
