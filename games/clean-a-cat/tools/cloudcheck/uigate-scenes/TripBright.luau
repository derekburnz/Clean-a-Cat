--!nocheck
-- TripBright (issue 5208, switch tripBright): the Expeditions window in strong colours. TripBrightBoard: two open and two
-- locked expeditions, a crew on its way and one back. TripBrightCrew: pets to pick, two picked. TripBrightResult: a crew
-- that won. Fails when a card is pale, a word straight on it is not white with an outline, a bar is pale, or opening the
-- window again builds its cards again.
local h = ...

local function pets()
	return {
		{ id = 1, kind = "Clover", star = 1 },
		{ id = 2, kind = "Ghost", star = 1 },
		{ id = 3, kind = "Ooze", star = 1 },
		{ id = 4, kind = "Glitch", star = 2 },
		{ id = 5, kind = "Angler", star = 1 },
		{ id = 6, kind = "Nebula", star = 1, slot = "player" },
		{ id = 7, kind = "Dragon", star = 1 },
		{ id = 8, kind = "Blaze", star = 1 },
		{ id = 9, kind = "Clover", star = 1 },
		{ id = 10, kind = "Ooze", star = 3 },
		{ id = 11, kind = "Clover", star = 1 },
		{ id = 12, kind = "Ghost", star = 2 },
	}
end

local function on()
	h.flag("catHotel", true)
	h.flag("expansionDoor", true)
	h.flag("hotelExpeditions", true)
	h.flag("expeditionBoard", true)
	h.flag("menuTidy", true)
	h.flag("tripBright", true)
end

local function away()
	local t = os.time()
	return {
		open = true,
		wins = { easy = 3, medium = 1 },
		crews = {
			["1"] = { key = "medium", pets = { 1, 2 }, startAt = t - 900, endsAt = t + 900 },
			["2"] = { key = "easy", pets = { 9 }, startAt = t - 700, endsAt = t - 100 },
		},
		now = t,
		nextBow = "Silk",
	}
end

local function tap(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local layer = gui and gui:FindFirstChild("Expeditions", true)
	local target = layer and layer:FindFirstChild(name, true)
	if target == nil then
		error("tripBright: no " .. name)
	end
	h.UIShim.fire(h.UIShim.eventOf(target, "Activated"))
end

local function layer()
	return game:GetService("Players").LocalPlayer
		:FindFirstChildOfClass("PlayerGui")
		:FindFirstChild("Expeditions", true)
end

local function white(c)
	return math.min(c.R, c.G, c.B) > 0.9
end

-- A result card another scene left open covers the board: Done until none is left.
local function clear()
	local window = layer()
	for _ = 1, 5 do
		local done = window and window:FindFirstChild("Done", true)
		if done == nil then
			return
		end
		h.UIShim.fire(h.UIShim.eventOf(done, "Activated"))
	end
end

-- `name` has a strong face, and `label` on it is white with an outline.
local function check(name, label)
	local card = layer():FindFirstChild("Board", true):FindFirstChild(name, true)
	if card == nil or card:FindFirstChild("BrightFace") == nil then
		error(`tripBright: {name} is pale`, 0)
	end
	local word = card:FindFirstChild(label, true)
	if not white(word.TextColor3) or word:FindFirstChildOfClass("UIStroke") == nil then
		error(`tripBright: {label} on {name} is not white with an outline`, 0)
	end
	local track = card:FindFirstChild("Track", true)
	if track and white(track.BackgroundColor3) then
		error(`tripBright: the bar on {name} is pale`, 0)
	end
end

local function board()
	for _, name in { "Tripeasy", "Tripmedium", "Triphard", "Tripextreme", "Crew1", "Crew2" } do
		check(name, "Name")
	end
end

return {
	scenes = {
		{
			"TripBrightBoard",
			function()
				on()
				h.UI.setExpeditions(away(), 0, pets())
				h.UI.open("Expeditions")
				clear()
				h.UIShim.advance(0.3)
				board()
				local before = layer():FindFirstChild("Tripeasy", true)
				h.UI.closeAll()
				h.UIShim.advance(0.3)
				h.UI.open("Expeditions")
				clear()
				h.UIShim.advance(0.3)
				if layer():FindFirstChild("Tripeasy", true) ~= before then
					error("tripBright: opening the window again built its cards again", 0)
				end
				-- one more win opens Hard: the kept board shows it
				local view = away()
				view.wins.medium = 3
				h.UI.setExpeditions(view, 0, pets())
				h.UIShim.advance(0.3)
				if layer():FindFirstChild("Triphard", true):FindFirstChild("Lock", true) then
					error("tripBright: Hard still shows its lock", 0)
				end
				h.UI.setExpeditions(away(), 0, pets())
				h.UIShim.advance(0.3)
				board()
			end,
		},
		{
			"TripBrightCrew",
			function()
				on()
				local view = away()
				view.crews = {}
				h.UI.setExpeditions(view, 0, pets())
				h.UI.open("Expeditions")
				clear()
				tap("Tripmedium")
				tap("Pet3")
				tap("Pet4")
				check("Pet4", "Share")
				check("Pet5", "Share")
			end,
		},
		{
			"TripBrightResult",
			function()
				on()
				local view = away()
				view.crews = {}
				h.UI.setExpeditions(view, 0, pets())
				h.UI.open("Expeditions")
				clear()
				h.UI.showExpeditionResult("easy", true, 150, "+3 Speedy Soap", "supply", { 9 })
				h.UIShim.advance(0.3)
				check("Result", "Title")
			end,
		},
	},
	close = clear,
}
