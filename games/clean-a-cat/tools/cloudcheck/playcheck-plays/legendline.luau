--!nocheck
-- legendline (issue 5218, switch spaRarer): the scripted Legendary walks in by itself after Spa Level 2, with nothing
-- tapped, whatever the line looks like as the level is built: nobody asked for a customer yet, an empty counter, a
-- customer about to walk in. With a full counter it waits, and comes at the first free place. Left alone it stays as
-- long as a special visitor, then goes home, and comes again (issue 5351).
local Play = {
	issue = 5351,
	about = "the scripted Legendary comes to an empty, a filling and a full line",
	seconds = 12,
	selftest = {
		{ off = { "spaRarer" }, want = { "no Legendary came" } },
	},
}

function Play.run()
	local Rules = shared("SpaRarerRules")
	local function told(bot)
		local n = 0
		for _, text in bot.notices do
			if text == Rules.LEGEND_NOTICE then
				n += 1
			end
		end
		return n
	end
	local function line(bot)
		return services.SpaService.lineForWorkers(bot.player)
	end
	local function show(bot)
		local out = {}
		for _, each in line(bot) do
			table.insert(out, each.kind)
		end
		return `{bot.name}: told {told(bot)}, mark {bot:attr(Rules.ATTRIBUTE)}, carry {bot:carry()}, places {bot:attr(
			SpaRules.BENCH_ATTRIBUTE
		)}, line {table.concat(out, " ")}`
	end
	-- it is here: its notice came, or a Legendary rolled before it was waiting already and is the present (SpaRarerRules.inLine)
	local function here(bot)
		return told(bot) == 1 or bot:attr(Rules.ATTRIBUTE) ~= nil
	end
	-- the seconds until it came, at most `most`
	local function waited(bot, most)
		for second = 0, most do
			if here(bot) then
				return second
			end
			task.wait(1)
		end
		return nil
	end
	local function start(name, id)
		saved(id, {
			stars = 5,
			coins = 5000,
			stations = { SecondTub = true, Counter1 = true, WaitSeats1 = true },
			index = { Starcoat = { washed = true, resident = false } },
		})
		return join(name, id)
	end
	local function build(bot)
		bot:up("RequestBuild", "SpaTier2")
		task.wait(1)
		if bot:save().stations.SpaTier2 ~= true then
			fail("Spa Level 2 was not built", bot.name)
		end
	end
	-- the front cat into the arms: its place is kept (catBack), so the counter is one shorter only once it is in a tub
	local function toTub(bot)
		bot.cat = nil
		for _ = 1, 20 do
			if bot:carry() == CarryRules.ARMS then
				break
			end
			bot:nearCounter(1)
			bot:up("RequestTakeCat", 1)
			task.wait(1)
		end
		for _ = 1, 20 do
			if bot.cat then
				return
			end
			bot:nearTub()
			bot:up("RequestPlaceCat")
			task.wait(1)
		end
		fail("no cat went into the tub", bot.name)
	end

	-- nobody asked for a customer yet: the first one of the visit brings it
	local none = start("None", 731)
	build(none)
	task.wait(Rules.AFTER_SECONDS + 1)
	none:up("RequestCat")
	local at = waited(none, 60)
	if at == nil then
		fail("no Legendary came", "nobody asked yet", show(none))
	else
		count("came")
	end

	-- one customer in, and taken to the tub: the counter is empty as the level is built
	local empty = start("Empty", 732)
	empty:up("RequestCat")
	task.wait(2)
	toTub(empty)
	build(empty)
	at = waited(empty, 60)
	if at == nil then
		fail("no Legendary came", "an empty counter", show(empty))
	else
		count("came")
	end

	-- the level is built at a few moments of the 12 seconds between two arrivals, so a customer walks in before, at and after
	-- the moment the Legendary is owed
	for offset = 0, 12, 6 do
		local bot = start("Filling" .. offset, 740 + offset)
		bot:up("RequestCat")
		task.wait(2 + offset)
		build(bot)
		at = waited(bot, 60)
		if at == nil then
			fail("no Legendary came", "filling " .. offset, show(bot))
		else
			count("came")
		end
		bot:leave()
		task.wait(2)
	end

	-- a full counter: it waits, nobody is sent away, and it takes the first free place
	local full = start("Full", 733)
	full:up("RequestCat")
	task.wait(90)
	local size = full:attr(SpaRules.BENCH_ATTRIBUTE)
	build(full)
	if waited(full, 30) ~= nil and full:attr(Rules.ATTRIBUTE) == nil then
		fail("it came and was not marked", show(full))
	end
	if #line(full) > size then
		fail("the line grew past its places", #line(full), size)
	end
	if not here(full) then
		toTub(full)
		at = waited(full, 60)
		if at == nil then
			fail("no Legendary came", "a full counter, one taken", show(full))
		end
	end
	if here(full) then
		count("came")
	end

	-- nobody washes it: the bar is a special visitor's, and once it went home another comes
	for index = 1, 2 do
		local alone = start("Alone" .. index, 760 + index)
		alone:up("RequestCat") -- the first customer stands at the door, so the Legendary waits in the line
		task.wait(3)
		build(alone)
		if waited(alone, 60) == nil then
			fail("no Legendary came", "left alone", show(alone))
			continue
		end
		local before = told(alone)
		local stood = 0
		while alone:attr(Rules.ATTRIBUTE) ~= nil and stood < 600 do
			task.wait(1)
			stood += 1
		end
		if stood < 170 then
			fail("the Legendary left too soon", stood, show(alone))
		elseif stood >= 600 then
			fail("the Legendary never left", show(alone))
		end
		for _ = 1, 150 do
			if told(alone) > before or alone:attr(Rules.ATTRIBUTE) ~= nil then
				break
			end
			task.wait(1)
		end
		if alone:attr(Rules.ATTRIBUTE) == nil then
			fail("it did not come again after it left unwashed", show(alone))
		else
			count("came again")
		end
		alone:leave()
		task.wait(2)
	end
	atLeast("came", 6)
	atLeast("came again", 2)
end

return Play
