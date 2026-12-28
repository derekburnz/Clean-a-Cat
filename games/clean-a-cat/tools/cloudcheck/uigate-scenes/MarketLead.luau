--!nocheck
-- MarketLead (issue 4950, switch marketLead): the way to the Market's free gift, with GuideController's own Go on the
-- quest "Get a Market gift" and a stand of its own in the town. The scene fails when the floor arrow is gone 60
-- seconds after Go, when it stays once the Market is open, when the yellow arrow is not on FREE there, when it is
-- there on another quest, or when it stays after the gift is taken. Drawn: the Market with the arrow on FREE.
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local FloorTrail = h.UIShim.require(CLIENT .. "Spa.FloorTrail")
local GuideArrow = h.UIShim.require(CLIENT .. "UI.GuideArrow")
local Guide = h.UIShim.require(CLIENT .. "Controllers.GuideController")
local GuideRules = h.UIShim.require(SHARED .. "GuideRules")
local SpaLayout = h.UIShim.require(SHARED .. "SpaLayout")
local TownPropRules = h.UIShim.require(SHARED .. "TownPropRules")
local player = game:GetService("Players").LocalPlayer

local NAMES = { GuideRules.AT_ATTRIBUTE, GuideRules.COUNT_ATTRIBUTE, GuideRules.READY_ATTRIBUTE }
local before = {}
for _, name in NAMES do
	before[name] = player:GetAttribute(name)
end

local made = {} -- what this file put in the Workspace

local function check(ok, what)
	if not ok then
		error(`marketLead: {what}`, 0)
	end
end

local function folder(parent, name)
	local found = parent:FindFirstChild(name)
	if found == nil then
		found = Instance.new("Folder")
		found.Name = name
		found.Parent = parent
		table.insert(made, found)
	end
	return found
end

local function stand()
	local town = folder(folder(workspace, SpaLayout.PLOTS_FOLDER), SpaLayout.RING_NAME)
	local stations = folder(town, TownPropRules.FOLDER)
	local name = TownPropRules.NAME_PREFIX .. "Stall"
	if stations:FindFirstChild(name) == nil then
		local model = Instance.new("Model")
		model.Name = name
		local part = Instance.new("Part")
		part.Position = Vector3.new(60, 1, 60)
		part.Parent = model
		model.PrimaryPart = part
		model.Parent = stations
		table.insert(made, model)
	end
end

local function on(id)
	player:SetAttribute(GuideRules.READY_ATTRIBUTE, nil)
	player:SetAttribute(GuideRules.COUNT_ATTRIBUTE, 0)
	for index, step in GuideRules.TEN do
		if step.id == id then
			player:SetAttribute(GuideRules.AT_ATTRIBUTE, GuideRules.TEN_BASE + index)
		end
	end
	Guide.refresh()
end

local function look()
	Guide.check()
	h.UIShim.advance(0.4)
	Guide.check()
end

local function tile(slot, icon, name, short, price)
	return {
		slot = slot,
		icon = icon,
		priceText = price,
		say = name,
		done = false,
		afford = true,
		name = name,
		short = short,
		left = 1,
		free = if slot == "free" then true else nil,
	}
end

local function stock(free)
	local tiles = {
		tile("s1", "CrateBubble", "Bubble Crate", "Random pet", "3,000"),
		tile("s2", "SupplyRibbon", "Spa Kit", "Every supply", "1,500"),
		tile("s3", "SupplyBomb", "Lucky Kit", "Rare cats and bows", "1,500"),
	}
	if free then
		table.insert(tiles, 1, tile("free", "SupplyShampoo", "Wash Kit", "Coins and speed", "FREE"))
	end
	h.UI.setStall({ next = "New stock 4:05", grid = true, trim = true, tiles = tiles })
end

local function start()
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"goalCardPanel",
			"questTracker",
			"guideQuest",
			"guideGo",
			"goalPath",
			"goalVariety",
			"goArrow",
			"goGone",
			"goTub",
			"arrowGate",
			"tutorialTrail",
			"trailLine",
			"goalArrow",
			"goalSlim",
			"townStall",
			"stallStock",
			"stallTrim",
			"marketRoom",
			"marketFree",
			"spaSupplies",
			"phoneFill",
			"windowFit",
			"edgeRoom",
			"textSizeFit",
			"coinBand",
			"questTen",
			"marketLead",
		}
	do
		h.flag(name, true)
	end
	h.hud(true)
	h.UI.closeAll()
	h.UI.setCoins(0)
	GuideArrow.point(nil)
	FloorTrail.hide()
	stand()
	stock(true)
end

return {
	scenes = {
		{
			"MarketLead",
			function()
				start()
				on("petJo")
				h.UI.open("Stall")
				look()
				local early = GuideArrow.pointed()
				check(early == nil or early.Name ~= "Free", "an arrow on FREE on another quest")
				h.UI.closeAll()
				on("visitStall")
				Guide.go("visitStall")
				look()
				local spot = FloorTrail.target()
				check(spot ~= nil, "Go shows no arrow to the Market")
				h.UIShim.advance(60)
				look()
				check(FloorTrail.target() == spot, "the arrow is gone before the player is there")
				h.UI.open("Stall")
				look()
				check(FloorTrail.target() == nil, "the floor arrow stays with the Market open")
				local arrow = GuideArrow.pointed()
				check(arrow and arrow.Name == "Free", "no arrow on FREE")
				-- taken: the card goes, and a moment later the quest is paid
				stock(false)
				look()
				check(GuideArrow.pointed() == nil, "an arrow is left once the gift is taken")
				on("spaTier2")
				look()
				check(GuideArrow.pointed() == nil, "an arrow is left on the next quest")
				-- drawn, and shut and opened again on the way there: still on FREE
				stock(true)
				on("visitStall")
				h.UI.closeAll()
				look()
				check(GuideArrow.pointed() == nil, "an arrow is left with the Market shut")
				h.UI.open("Stall")
				h.UIShim.advance(1.5) -- past the pop-in
				look()
				arrow = GuideArrow.pointed()
				check(arrow and arrow.Name == "Free", "no arrow on FREE the second time")
			end,
		},
	},
	close = function()
		for _, name in NAMES do
			player:SetAttribute(name, before[name])
		end
		h.UI.closeAll()
		Guide.refresh()
		look()
		GuideArrow.point(nil)
		FloorTrail.hide()
		for index = #made, 1, -1 do
			made[index]:Destroy()
		end
		table.clear(made)
	end,
}
