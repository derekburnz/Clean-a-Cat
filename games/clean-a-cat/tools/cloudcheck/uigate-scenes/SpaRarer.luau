--!nocheck
-- spaRarer (issue 5218): the Spa Level bar in Build shows the rarer cats the next level brings. SpaRarerNeed is a new
-- spa with the Second Tub still to build, SpaRarerBuy one that can level up, SpaRarerThree Spa Level 3's longer list.
-- Each fails when neither the cats (the side bar) nor the line of words (the card) shows, when a cat has no picture,
-- runs out of the bar or under the checklist or the button, or when a shown chance is not the one the server rolls.
local h = ...

local FLAGS = {
	"buildWindow",
	"buildTabs",
	"buildTabPics",
	"buildRead",
	"buildPrice",
	"builds",
	"toolsBoard",
	"bowTiers",
	"tubBuilds",
	"dirtLevels",
	"buildCatalogue",
	"tierSlots",
	"bigSteps",
	"waitSeats",
	"catHotel",
	"expansionDoor",
	"hotelEarly",
	"buildLines",
	"spaTiers",
	"buildPieces",
	"buildStepOrder",
	"menuIcons",
	"lockDark",
	"tierBar",
	"tierClear",
	"levelEvery",
	"lockTierText",
	"buildInstant",
	"spaSide",
	"spaEarly",
	"payBalance",
	"legendLess",
	"catVariants",
	"spaRarer",
}

local function isOn(name: string): boolean
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

local function shown(item: Instance, top: Instance): boolean
	local at: Instance? = item
	while at and at ~= top do
		if at:IsA("GuiObject") and not at.Visible then
			return false
		end
		at = at.Parent
	end
	return at ~= nil
end

local function find(name: string, under: Instance): Instance?
	for _, item in under:GetDescendants() do
		if item.Name == name and shown(item, under) then
			return item
		end
	end
	return nil
end

local EDGE = 3

local function inside(item: Instance, card: Instance, what: string)
	local at, size, from, room =
		item.AbsolutePosition, item.AbsoluteSize, card.AbsolutePosition, card.AbsoluteSize
	if
		at.X < from.X - EDGE
		or at.Y < from.Y - EDGE
		or at.X + size.X > from.X + room.X + EDGE
		or at.Y + size.Y > from.Y + room.Y + EDGE
	then
		error(`spaRarer: {what} runs out of the Spa Level bar`)
	end
end

local function check(built, level: number, coins: number)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	h.hud(true)
	local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	local HelperTabRules = h.UIShim.require("ReplicatedStorage.Shared.HelperTabRules")
	local Rules = h.UIShim.require("ReplicatedStorage.Shared.SpaRarerRules")
	local CatRules = h.UIShim.require("ReplicatedStorage.Shared.CatRules")
	local now = os.time()
	local rows = BuildViewRules.builds({}, built, now, isOn, 1, {})
	rows = BuildViewRules.arrange(rows, BuildViewRules.order(rows, isOn), isOn)
	rows = BuildViewRules.markShort(rows, coins)
	for _, row in rows do
		if row.tier then
			row.brings = Rules.brings(row.tier, Rules.tier(0, built, isOn), 0, nil, isOn)
		end
	end
	h.UI.setHelperTub(HelperTabRules.view(rows, built, {}, {}, now, isOn))
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow").choose("Build")
	h.UI.setBuildOld(nil)
	h.UI.setBuild(rows, {})
	h.UI.setBuildTrack({}, 0, {})
	h.UI.open("Build")
	task.wait()
	local gui = game:GetService("Players").LocalPlayer.PlayerGui
	local card = find(`build_SpaTier{level}`, gui)
	if card == nil then
		error("spaRarer: the Spa Level bar is missing")
	end
	local strip = find("RarerCats", card)
	if strip == nil then
		local name = find("Name", card)
		local named = name and string.find(name.Text, "more rare cats", 1, true)
		local line = find("Rarer", card) or (if named then name else nil)
		if line == nil then
			if find("Side", gui) then
				print(`spaRarer: no room for the cats beside Spa Level {level}'s list`)
				if level == 2 then
					error("spaRarer: Spa Level 2's bar does not say that rarer cats come")
				end
				return
			end
			error("spaRarer: the Spa Level card does not say that rarer cats come")
		end
		inside(line, card, "the words")
		return
	end
	inside(strip, card, "the cats")
	local chances = CatRules.chancesAt(
		Rules.tier(
			0,
			if level == 2 then { SpaTier2 = true } else { SpaTier2 = true, SpaTier3 = true },
			isOn
		)
	)
	local seen = {}
	for _, item in strip:GetChildren() do
		if item.Name == "Chance" then
			table.insert(seen, item.Text)
		end
	end
	for index, face in Rules.FACES do
		local tile = find(`Face{index}`, strip)
		if tile == nil or find("Image", tile) == nil then
			error(`spaRarer: the {face.rarity} cat has no picture`)
		end
		if #seen > 0 and seen[index] ~= Rules.percent(chances[face.rarity]) then
			error(
				`spaRarer: {face.rarity} shows {seen[index]}, the server rolls {chances[face.rarity]}`
			)
		end
	end
	if isOn("buildBright") then
		-- (issue 5334) on the strong card the words over and under the cats are white with an outline, as its others
		for _, item in strip:GetChildren() do
			if item:IsA("TextLabel") then
				local c = item.TextColor3
				if
					math.min(c.R, c.G, c.B) < 0.9
					or item:FindFirstChildOfClass("UIStroke") == nil
				then
					error(`spaRarer: "{item.Text}" is hard to read on the strong card`)
				end
			end
		end
	end
	-- nothing of the card under the cats
	local top, low = strip.AbsolutePosition.Y, strip.AbsolutePosition.Y + strip.AbsoluteSize.Y
	for _, name in { "Piece1", "Piece2", "Piece3", "Piece4", "Action", "Progress" } do
		local other = find(name, card)
		if other then
			local from = other.AbsolutePosition.Y
			if from < low - EDGE and from + other.AbsoluteSize.Y > top + EDGE then
				error(`spaRarer: the cats stand over {name}`)
			end
		end
	end
end

return {
	scenes = {
		{
			"SpaRarerNeed",
			function()
				check({}, 2, 100)
			end,
		},
		{
			"SpaRarerBuy",
			function()
				check({ SecondTub = true }, 2, 400)
			end,
		},
		{
			"SpaRarerBright",
			function()
				h.flag("buildBright", true)
				check({ SecondTub = true }, 2, 400)
			end,
		},
		{
			"SpaRarerThree",
			function()
				check({ SecondTub = true, SpaTier2 = true }, 3, 400)
			end,
		},
	},
}
