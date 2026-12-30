--!nocheck
-- CrewBackWord (issue 4870, switch crewBackWord): the Expeditions board with crews that are back and not collected.
-- "First" is the save of issue 4721: the first crew is back, no win yet. "Longest" has the widest words: a Medium and an
-- Easy crew back at once. Fails when a card says anything else; the gate itself fails words that are cut.
local h = ...

local UIShim = h.UIShim

local function open(wins, crews)
	for _, flag in
		{ "catHotel", "expansionDoor", "hotelExpeditions", "expeditionBoard", "crewBackWord" }
	do
		h.flag(flag, true)
	end
	h.UI.setExpeditions({ open = true, wins = wins, crews = crews, now = os.time() }, 0, {
		{ id = 1, kind = "Clover", star = 1 },
		{ id = 2, kind = "Clover", star = 1 },
		{ id = 3, kind = "Dragon", star = 1 },
	})
	h.UI.open("Expeditions")
	-- a result card another file's scene left on the board (every scene shares one client): Done, as a player would
	for _ = 1, 4 do
		local done = h.UI.windowFrame("Expeditions"):FindFirstChild("Done", true)
		if done == nil then
			break
		end
		UIShim.fire(UIShim.eventOf(done, "Activated"))
	end
end

local function expect(holder, name, want)
	local board = h.UI.windowFrame("Expeditions"):FindFirstChild("Board", true)
	local box = board:FindFirstChild(holder, true)
	local label = box and box:FindFirstChild(name, true)
	local got = label and label.Text
	if got ~= want then
		error(`CrewBackWord scene: {holder} {name} reads "{got}", not "{want}"`)
	end
end

local function back(key, id, sure)
	local t = os.time()
	return { key = key, pets = { id }, startAt = t - 700, endsAt = t - 100, sure = sure }
end

return {
	scenes = {
		{
			"CrewBackWordFirst",
			function()
				open({}, { ["1"] = back("easy", 1, true) })
				expect("Crew1", "Line", "Collect your win!")
				expect("Tripmedium", "Why", "Collect Easy")
				expect("Tripmedium", "Count", "0/3 wins")
				expect("Triphard", "Why", "Win Medium")
			end,
		},
		{
			"CrewBackWordLongest",
			function()
				open(
					{ easy = 3, medium = 2 },
					{ ["1"] = back("medium", 1), ["2"] = back("easy", 2) }
				)
				expect("Crew1", "Line", "Back! Tap Collect")
				expect("Crew2", "Line", "Back! Tap Collect")
				expect("Triphard", "Why", "Collect Medium")
				expect("Triphard", "Count", "2/3 wins")
			end,
		},
	},
}
