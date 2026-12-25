--!nocheck
-- TopScrolls (switch topScrolls, issue 4591; Derek 2026-12-25: "Don't make the odds and bell amount you have inside
-- the snow globe menu sticky on mobile"): the Snow Globe and the Winter Bells windows, at their top and scrolled. Each
-- scene fails (a script error) when, on a phone, the top line (chances, Odds and bells; end date and bells) is not the
-- first thing in the list or stays put as the list scrolls, and when, on any other screen, it does not stand still.
local h = ...

local UserInputService = game:GetService("UserInputService")

local function ui(name)
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI." .. name)
end

local function flags()
	for _, name in
		{
			"christmasEvent",
			"snowCrate",
			"eventGacha",
			"eventClear",
			"globeTidy",
			"globeKeep",
			"boothKeep",
			"windowFit",
			"windowBig",
			"topScrolls",
		}
	do
		h.flag(name, true)
	end
	h.allButtons(true)
	h.UI.setWashStage(nil)
end

local function booth()
	flags()
	local BellViewRules = h.UIShim.require("ReplicatedStorage.Shared.BellViewRules")
	local pill = BellViewRules.pill(true, true, 1240, 120, true, false)
	h.UI.setBells(pill, {
		bells = pill.text,
		gift = true,
		rows = BellViewRules.rows({}, 1240),
		presents = {},
		snow = BellViewRules.snow(true, true, 2, 1240, "Crate", "12%"),
	})
	ui("EventBoothWindow").setGacha(true)
	h.UI.open("EventBooth")
	h.UIShim.advance(1.5)
end

local function globe()
	flags()
	local GachaViewRules = h.UIShim.require("ReplicatedStorage.Shared.GachaViewRules")
	h.UI.setGacha(true, {
		bells = "1,240",
		sure = GachaViewRules.sureText(7),
		shards = "45",
		rolls = GachaViewRules.rolls(500, nil),
		featured = GachaViewRules.featured({}, 45),
		results = {},
	})
	h.UI.open("SnowGlobe")
	h.UIShim.advance(1.5)
end

-- The window's list (`listName` in the holder `holderName`) and its top line, wherever that stands.
local function find(holderName, listName)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == holderName and piece:IsA("Frame") then
			local list = piece:FindFirstChild(listName, true)
			local top = piece:FindFirstChild("Top", true)
			if list and top and list:IsA("ScrollingFrame") then
				return list, top
			end
		end
	end
	error(`TopScrolls: no list {listName} with a top line in {holderName}`)
end

local function check(holderName, listName, scrolled)
	local list, top = find(holderName, listName)
	local _, short = ui("Kit").screenScale()
	local phone = short and UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local before = top.AbsolutePosition.Y
	local rows = list:FindFirstChild("Inside")
	local rowsBefore = rows.AbsolutePosition.Y
	if phone and (before < list.AbsolutePosition.Y or before > list.AbsolutePosition.Y + 12) then
		error(`TopScrolls: {holderName}: the top line is not the list's first row`)
	end
	local far = list.AbsoluteCanvasSize.Y - list.AbsoluteWindowSize.Y
	if phone and far < 1 then
		return -- every card fits: nothing scrolls
	end
	local by = math.min(60, math.max(far, 0))
	list.CanvasPosition = Vector2.new(0, by)
	h.UIShim.advance(0.3)
	local moved = before - top.AbsolutePosition.Y
	local went = rowsBefore - rows.AbsolutePosition.Y
	if phone and (went < 1 or math.abs(moved - went) > 1) then
		error(`TopScrolls: {holderName}: the cards went {went} px and its top line {moved}`)
	elseif not phone and math.abs(moved) > 0.5 then
		error(`TopScrolls: {holderName}: the top line moved {moved} px off a phone`)
	end
	if not scrolled then
		list.CanvasPosition = Vector2.zero
		h.UIShim.advance(0.3)
	end
end

return {
	scenes = {
		{
			"TopScrollsGlobe",
			function()
				globe()
				check("Globe", "Body", false)
			end,
		},
		{
			"TopScrollsGlobeDown",
			function()
				globe()
				check("Globe", "Body", true)
			end,
		},
		{
			"TopScrollsBooth",
			function()
				booth()
				check("Booth", "Shop", false)
			end,
		},
		{
			"TopScrollsBoothDown",
			function()
				booth()
				check("Booth", "Shop", true)
			end,
		},
	},
	close = function()
		h.UI.close("SnowGlobe")
		h.UI.close("EventBooth")
		ui("EventBoothWindow").setGacha(false)
	end,
}
