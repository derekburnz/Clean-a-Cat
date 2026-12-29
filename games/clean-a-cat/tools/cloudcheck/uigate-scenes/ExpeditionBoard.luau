--!nocheck
-- ExpeditionBoard (issue 3571, switch expeditionBoard): the reworked Expedition Desk window. The board fresh, the board
-- with Hard open and two crews away (one back), the crew page of Medium with a picked crew, the crew page of Hard with
-- a crew short of its Rare, and a result card with Send again.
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
		error("ExpeditionBoard scene: no " .. name)
	end
	h.UIShim.fire(h.UIShim.eventOf(target, "Activated"))
end

return {
	scenes = {
		{
			"ExpeditionBoardFresh",
			function()
				on()
				h.UI.setExpeditions(
					{ open = true, wins = {}, crews = {}, now = os.time(), nextBow = "Silk" },
					0,
					pets()
				)
				h.UI.open("Expeditions")
			end,
		},
		{
			"ExpeditionBoardAway",
			function()
				on()
				h.UI.setExpeditions(away(), 0, pets())
				h.UI.open("Expeditions")
			end,
		},
		{
			"ExpeditionBoardCrew",
			function()
				on()
				local view = away()
				view.crews = { ["1"] = view.crews["1"] } -- a crew free: with none the page stays shut (tripFull)
				h.UI.setExpeditions(view, 0, pets())
				h.UI.open("Expeditions")
				tap("Tripmedium")
				tap("Pet7")
				tap("Pet4")
			end,
		},
		{
			"ExpeditionBoardNeed",
			function()
				on()
				local view = away()
				view.wins = { easy = 3, medium = 3, hard = 1 }
				view.crews = {}
				h.UI.setExpeditions(view, 0, pets())
				h.UI.open("Expeditions")
				tap("Triphard")
				tap("Pet11")
			end,
		},
		{
			"ExpeditionBoardResult",
			function()
				on()
				local view = away()
				view.crews = { ["1"] = view.crews["1"] }
				h.UI.setExpeditions(view, 0, pets())
				h.UI.open("Expeditions")
				h.UI.showExpeditionResult("easy", true, 150, "+3 Speedy Soap", "supply", { 9 })
			end,
		},
	},
}
