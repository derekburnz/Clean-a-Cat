--!nocheck
-- nextday (issue 5300, switch returnWho): new players come, some twice, and leave; a day goes by and some come back. Our
-- own store must hold each new player's first day once, with the words of the whole day, and each return once.
local Play = {
	issue = 5300,
	about = "each new player's first day and their return the next day are counted once, in the same words",
	seconds = 3,
	selftest = {
		{ off = { "returnWho" }, want = { "the count is wrong" } },
	},
}
local DAY = 86400

function Play.run()
	local Rules, Tally = shared("ReturnWhoRules"), shared("EventTallyRules")
	local store = Server.store(Tally.STORE)
	local data = Server.store("CleanACat_Saves")

	local function visit(name, id, change)
		local bot = join(name, id)
		task.wait(2)
		if change then
			change(bot:save())
		end
		bot:leave()
		task.wait(2)
	end
	local function dayPasses(id)
		data["Player_" .. id].Data.createdAt -= DAY
	end
	local function check(when, want)
		task.wait(Tally.FLUSH_SECONDS + 5)
		local held = {}
		for _, entry in store do
			for row, n in entry.counts do
				if string.match(row, "^return_who|") then
					held[row] = (held[row] or 0) + n
				end
			end
		end
		for words, n in want do
			local row = `return_who|{words}|same_day|`
			if held[row] ~= n then
				fail("the count is wrong", when, row, `held {held[row] or 0}, not {n}`)
			end
			held[row] = nil
			count("rows")
		end
		for row, n in held do
			fail("the count is wrong", when, row, `held {n}, not 0`)
		end
	end

	local short, busy = Rules.words(9, false, false), Rules.words(9, true, true)
	saved(904, { createdAt = os.time() - 5 * DAY }) -- not a new player
	visit("Old", 904)
	visit("Once", 901)
	visit("Twice", 902)
	visit("Twice", 902, function(save) -- the same day again: a gift and a helper this time
		save.checkin.days = 1
		save.workers.Jo = { level = 1 }
	end)
	visit("Gone", 903)
	local first = { [`first_day|{short}`] = 3, [`taken_back|{short}`] = 1, [`first_day|{busy}`] = 1 }
	check("after the first day", first)

	for _, id in { 901, 902, 903 } do
		dayPasses(id)
	end
	visit("Once", 901)
	visit("Once", 901) -- a second visit on the next day counts no more
	visit("Twice", 902)
	dayPasses(903)
	visit("Gone", 903) -- two days later: no return
	first[`next_day|{short}`] = 1
	first[`next_day|{busy}`] = 1
	check("after the next day", first)
	for _, id in { 901, 902, 903 } do
		if Rules.waiting(data["Player_" .. id].Data.funnel) then
			fail("the mark stays in the save", id)
		end
	end
	atLeast("rows", 8)
end

return Play
