--!nocheck
-- SpecialRuby (issue 5219, switch specialRuby): Special is ruby red, not a second purple beside Epic. Rings: the
-- counter's round face, the gem and the pill of all six rarities side by side; fails when Special's hue is within 60
-- degrees of Epic's. Queue: an Epic, a Legendary and a special visitor's cat in "Who's next?". Index: the Special
-- block; both fail when a Special outline is still lilac, or the gold a Legendary has.
local h = ...

local UI = "StarterPlayer.StarterPlayerScripts.Client.UI."
local Kit = h.UIShim.require(UI .. "Kit")
local RarityTag = h.UIShim.require(UI .. "RarityTag")
local BrightRow = h.UIShim.require(UI .. "BrightRow")

local CATS = {
	{ "Tabby", "Common" },
	{ "Tuxedo", "Uncommon" },
	{ "Calico", "Rare" },
	{ "LilacCloud", "Epic" },
	{ "Starcoat", "Legendary" },
	{ "Bathtile", "Special" },
}

local function gui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local function hueApart(a, b)
	local d = math.abs((a:ToHSV()) - (b:ToHSV())) * 360
	return math.min(d, 360 - d)
end

local function wantRuby(where, edge)
	local bright = BrightRow.of(Kit.SPECIAL_RUBY).rim -- (indexBright, queueBright) the ruby's own darker rim
	if edge == nil or (edge.Color ~= Kit.SPECIAL_RUBY and edge.Color:ToHex() ~= bright:ToHex()) then
		error(`{where}: a Special outline is not the ruby`)
	end
end

local function rings()
	h.hud(false)
	h.flag("specialRuby", true)
	if hueApart(Kit.RARITY.Special, Kit.RARITY.Epic) < 60 then
		error("SpecialRuby: Special's colour is close to Epic's")
	end
	local screen = Instance.new("ScreenGui")
	screen.Name = "SpecialRuby"
	screen.Parent = gui()
	h.UI.specialRuby = screen
	local wide = math.min(116, workspace.CurrentCamera.ViewportSize.X / 6 - 3)
	for i, cat in CATS do
		local spot = Instance.new("Frame")
		spot.Name = cat[2]
		spot.BackgroundColor3 = Kit.CREAM
		spot.Size = UDim2.fromOffset(wide, 150)
		spot.AnchorPoint = Vector2.new(0.5, 0.5)
		spot.Position = UDim2.new(0.5, (i - 3.5) * (wide + 2), 0.55, 0)
		spot.Parent = screen
		local face = RarityTag.drawFace(spot, cat[1], cat[2], 1, 72, 5)
		face.Position = UDim2.new(0.5, -36, 0, 12)
		local gem = RarityTag.drawGem(spot, cat[2], 28, 2)
		gem.Position = UDim2.new(0.5, 40, 0, 88)
		local pill = Kit.rarityChip(spot, cat[2], 28, 1, wide - 4)
		pill.AnchorPoint = Vector2.new(0.5, 1)
		pill.Position = UDim2.new(0.5, 0, 1, -10)
	end
end

local function queue()
	h.hud(true)
	h.flag("specialRuby", true)
	h.flag("queueWindow", true)
	local QueueViewRules = h.UIShim.require("ReplicatedStorage.Shared.QueueViewRules")
	local cards = QueueViewRules.cards(
		{ "LilacCloud", "Starcoat", "Bathtile" },
		h.indexEntries(),
		{}
	)
	h.UI.setQueue(cards, QueueViewRules.headline(cards, 1), {})
	h.UI.open("Queue")
	wantRuby(
		"SpecialRubyQueue",
		gui():FindFirstChild("Customer3", true):FindFirstChildOfClass("UIStroke")
	)
end

local function index()
	h.hud(true)
	for _, name in
		{
			"specialRuby",
			"catIndexWindow",
			"indexTabs",
			"indexOneList",
			"indexLegend",
			"legendPolish",
			"specialVisitors",
			"moreCats",
		}
	do
		h.flag(name, true)
	end
	h.UI.setIndex(h.indexMilestoneEntries(30), {}, 2)
	h.UI.open("CatIndex")
	h.UI.showIndexTab("Cats", "Special", nil)
	wantRuby(
		"SpecialRubyIndex",
		gui():FindFirstChild("HeadSpecial", true):FindFirstChildOfClass("UIStroke")
	)
end

return {
	scenes = {
		{ "SpecialRubyRings", rings },
		{ "SpecialRubyQueue", queue },
		{ "SpecialRubyIndex", index },
	},
	close = function()
		local screen = h.UI.specialRuby
		if screen then
			h.UI.specialRuby = nil
			screen:Destroy()
		end
	end,
}
