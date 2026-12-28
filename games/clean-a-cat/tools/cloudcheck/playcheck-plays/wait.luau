--!nocheck
-- wait (issue 4633): the player stands idle until a waiting cat's heart bar is almost empty, then takes another cat and
-- keeps washing it. The almost empty one must leave within a few seconds, and the wash must hold the others' bars.
local Play = {
	issue = 4633,
	about = "a cat at an empty heart bar leaves, also during a wash, and the wash holds the others",
	seconds = 6,
	selftest = {
		{ off = { "emptyLeaves" }, want = { "a cat stays at an empty heart bar" } },
	},
}

function Play.run()
	local HeartRules, SpecialRules = shared("HeartRules"), shared("SpecialRules")
	saved(
		601,
		{
			stations = everyBuild(),
			expansionUnlocked = true,
			asks = { [SpecialRules.FIRST_DONE] = true },
		}
	)
	local bot = join("Wes", 601)
	local hearts, line, gone = {}, {}, {}
	bot.onEvent = function(event, x)
		if event == "CustomerQueue" then
			line, hearts = x[1], x[4] or {}
		elseif event == "CustomerLeft" then
			table.insert(gone, x[2])
		end
	end
	local function left(place)
		local h = hearts[place]
		return if h == nil then nil else h[5] or HeartRules.left(h[1], h[2], WS:GetServerTimeNow())
	end
	bot:up("RequestCat")
	for _ = 1, 4 do
		local low = nil
		for _ = 1, 4000 do -- idle until a bar behind the door's cat has 1 to 3% left
			for place = 2, #line do
				local share = left(place)
				if share and share > 0.01 and share < 0.03 then
					low = place
				end
			end
			if low and #line >= 3 and bot:carry() == "door" then
				break
			end
			low = nil
			task.wait(0.1)
		end
		if low == nil then
			fail("no bar ever ran low", `{#line} in line, carry {bot:carry()}`)
			return
		end
		local kind, before = line[low], #gone
		bot:nearCounter(1)
		bot:up("RequestTakeCat", 1)
		bot:nearTub()
		bot:up("RequestPlaceCat")
		task.wait(1)
		local held = 0 -- the bars the wash holds
		for place, h in hearts do
			if (left(place) or 0) > 0.1 and h[5] ~= nil then
				held += 1
			end
		end
		for _ = 1, 10 do
			if bot.cat then
				bot:up("ReportWashBusy", bot.cat.id)
			end
			task.wait(1)
		end
		if table.find(gone, kind, before + 1) == nil then
			fail("a cat stays at an empty heart bar", kind, "10 s into the wash")
		end
		if #gone > before + 1 then
			fail("the wash did not hold the other bars", `{#gone - before} left`)
		end
		count("low bars")
		count(if held > 0 then "washes with others held" else "washes with nobody else")
		if bot.cat then
			bot:up("RequestGiveUp", bot.cat.id)
			bot.cat = nil
		end
		task.wait(3)
		bot:up("RequestCat")
	end
	atLeast("low bars", 4)
	atLeast("washes with others held", 1)
end

return Play
