--!nocheck
-- bedcat (issue 5185, switch bedCat): the cat on the spa's bed. No swap before the Main Quests are done, none for a cat
-- not washed; a washed one sits on the bed and its bonus counts; Suds comes back with none; the pick is there after a
-- rejoin; a name this server does not know shows Suds and stays in the save; the switch off brings Suds back.
local Play = {
	issue = 5185,
	about = "a washed cat swapped onto the bed for its bonus, and Suds back",
	seconds = 2,
}

function Play.run()
	local Rules, Guide, Perks = shared("BedCatRules"), shared("GuideRules"), shared("PerkRules")
	local SudsRules = shared("SudsRules")
	local done = { at = Guide.TEN_BASE + #Guide.TEN + 1, count = 0 }
	local index = {
		Cotton = { washed = true, resident = false },
		Rainbow = { washed = true, resident = false },
		Marble = { washed = false, resident = true },
	}
	local function player(name, id, changes)
		local save = { suds = SudsRules.DONE, stars = 50, index = index, guide = done }
		for key, value in changes do
			save[key] = value
		end
		saved(id, save)
		local bot = join(name, id)
		task.wait(1)
		return bot
	end
	-- the model name of the cat on the bot's bed
	local function bed(bot)
		local plot = shared("SpaLayout").plotModel(bot:slot())
		local folder = plot and plot:FindFirstChild("Mascot")
		local cat = folder and folder:FindFirstChild(SudsRules.NAME)
		return cat and cat:GetAttribute("BedCat") or (cat and SudsRules.NAME or nil)
	end
	local function ask(bot, cat)
		bot:up(Rules.REMOTE, cat)
		task.wait(1)
	end
	local function expect(what, got, want)
		if got ~= want then
			fail(what, `{got}`, `wanted {want}`)
		end
		count("checks")
	end

	local early = player("Early", 5101, { guide = { at = Guide.TEN_BASE + 4, count = 0 } })
	ask(early, "Cotton")
	expect("a swap before the Main Quests are done", early:save().bedCat, nil)

	local bot = player("Bed", 5102, {})
	expect("Suds is on the bed by default", bed(bot), SudsRules.NAME)
	local before = services.PetService.perks(bot.player)
	for _, bad in { "Marble", "Muffin", "NotACat", 5, {} } do
		ask(bot, bad)
		expect("a cat that may not be there", bot:save().bedCat, nil)
	end
	for _, cat in { "Cotton", "Rainbow" } do
		ask(bot, cat)
		expect("the pick is saved", bot:save().bedCat, cat)
		expect("the client is told", bot:attr(Rules.ATTRIBUTE), cat)
		expect("the pick is on the bed", bed(bot), cat)
		local perk, share = Rules.perkOf(cat)
		local now = services.PetService.perks(bot.player)
		local want = before[perk] + share
		if perk ~= "tips" then
			want = math.min(want, Perks.cap(perk))
		end
		if math.abs(now[perk] - want) > 1e-9 then
			fail("the bonus does not count", cat, perk, now[perk], want)
		end
	end
	RS:SetAttribute(`LiveFlag_{Rules.FLAG}`, false)
	task.wait(1)
	expect("the switch off shows Suds", bed(bot), SudsRules.NAME)
	expect("the switch off keeps the pick", bot:save().bedCat, "Rainbow")
	RS:SetAttribute(`LiveFlag_{Rules.FLAG}`, true)
	task.wait(1)
	expect("the switch on again", bed(bot), "Rainbow")
	ask(bot, SudsRules.NAME)
	expect("Suds is back in the save", bot:save().bedCat, nil)
	expect("Suds is back on the bed", bed(bot), SudsRules.NAME)

	local again = player("Again", 5103, { bedCat = "Cotton" })
	expect("the pick is there on joining", bed(again), "Cotton")
	local newer = player("Newer", 5104, { bedCat = "CatOfTomorrow" })
	expect("an unknown cat shows Suds", bed(newer), SudsRules.NAME)
	expect("an unknown cat stays in the save", newer:save().bedCat, "CatOfTomorrow")
end

return Play
