--!nocheck
-- FirstSure (issue 4234, switch firstSure): a save with no expedition win opens Garden Patrol and Auto fills. The
-- crew is one pet, the chance bar reads 100% and every spare pet's badge reads +100%. The scene fails when the window
-- shows anything else, and again with a win in the save, where one Common pet must read 25%.
local h = ...

local UIShim = h.UIShim

local function pets()
	return {
		{ id = 1, kind = "Clover", star = 1 },
		{ id = 2, kind = "Clover", star = 1 },
		{ id = 3, kind = "Ooze", star = 1, slot = "player" },
	}
end

local function open(wins)
	h.flag("catHotel", true)
	h.flag("expansionDoor", true)
	h.flag("hotelExpeditions", true)
	h.flag("expeditionBoard", true)
	h.flag("firstSure", true)
	h.UI.setExpeditions({ open = true, wins = wins, crews = {}, now = os.time() }, 0, pets())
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

local function tap(name)
	local target = h.UI.windowFrame("Expeditions"):FindFirstChild(name, true)
	if target == nil then
		error("FirstSure scene: no " .. name)
	end
	UIShim.fire(UIShim.eventOf(target, "Activated"))
end

local function words(holder, name)
	-- inside the board: the old window's own pieces stay in the frame, hidden, under some of the same names
	local board = h.UI.windowFrame("Expeditions"):FindFirstChild("Board", true)
	local box = board:FindFirstChild(holder, true)
	local label = box and box:FindFirstChild(name, true)
	if label == nil then
		error(`FirstSure scene: no {name} in {holder}`)
	end
	return label.Text
end

local function expect(what, got, want)
	if got ~= want then
		error(`FirstSure scene: {what} reads "{got}", not "{want}"`)
	end
end

return {
	scenes = {
		{
			"FirstSureCrew",
			function()
				open({})
				tap("Tripeasy")
				expect("a pet's share before a pick", words("Pet1", "Share"), "+100%")
				tap("Best")
				expect("the chance", words("Chance", "Percent"), "100%")
				local board = h.UI.windowFrame("Expeditions"):FindFirstChild("Board", true)
				local filled = 0
				for index = 1, 4 do
					if board:FindFirstChild(`Slot{index}`, true).Text == "" then
						filled += 1
					end
				end
				expect("the crew's size", filled, 1)
			end,
		},
		{
			"FirstSureAfterWin",
			function()
				open({ easy = 1 })
				tap("Tripeasy")
				expect("a pet's share", words("Pet1", "Share"), "+25%")
				tap("Pet1")
				expect("the chance", words("Chance", "Percent"), "25%")
			end,
		},
	},
}
