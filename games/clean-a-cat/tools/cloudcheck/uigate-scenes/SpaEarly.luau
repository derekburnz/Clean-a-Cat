--!nocheck
-- spaEarly (issue 4765): Spa Level 2 asks for the Second Tub alone and costs 250 coins; the Cat Hotel costs 400.
-- SpaEarlyNeed fails when the Spa Level card asks for more than the Second Tub; SpaEarlyBuy when the level has no
-- button at 250 coins, no 250 on screen, or the old price; SpaEarlyFree when a free level shows a price; SpaEarlyHotel when the Cat Hotel's row is not first in the
-- list, has no button at 400 coins or shows another price, or Spa Level 3's list names a step that cannot be built yet.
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
	"noVipRoom",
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
}

local function isOn(name: string): boolean
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

local function gui(): Instance
	return game:GetService("Players").LocalPlayer.PlayerGui
end

-- With spaTiersFree on (as live has it) the level costs nothing and its button carries no price. Each scene says which it
-- wants; nil puts the switch back as the size has it.
local function free(on: boolean?)
	local storage = game:GetService("ReplicatedStorage")
	storage:SetAttribute(
		"LiveFlag_spaTiersFree",
		if on == nil then storage:GetAttribute("UIGatePin_spaTiersFree") == true else on
	)
end

-- the Build window on its Buildings tab, its rows in the order the controller gives them
local function open(built, coins: number, costless: boolean?)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	free(costless == true)
	h.hud(true)
	local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	local BuildTabRules = h.UIShim.require("ReplicatedStorage.Shared.BuildTabRules")
	local HelperTabRules = h.UIShim.require("ReplicatedStorage.Shared.HelperTabRules")
	local now = os.time()
	local rows = BuildViewRules.builds({}, built, now, isOn, 1, {})
	rows = BuildViewRules.arrange(rows, BuildViewRules.order(rows, isOn), isOn)
	rows = BuildViewRules.markShort(rows, coins)
	for _, row in rows do
		if BuildTabRules.DECOR_IDS[row.id] then
			row.group = "decor"
		end
	end
	local upgrades = BuildViewRules.markShort(
		BuildViewRules.upgrades(isOn, function(id: string): boolean
			return id == "BubbleSoap"
		end, "Ribbon"),
		coins
	)
	h.UI.setHelperTub(HelperTabRules.view(rows, built, {}, {}, now, isOn))
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow").choose("Build")
	h.UI.setBuildOld(nil)
	h.UI.setBuild(rows, upgrades)
	h.UI.setBuildTrack({}, 0, {})
	h.UI.open("Build")
	task.wait()
	return rows
end

local function shown(item: Instance): boolean
	local at: Instance? = item
	while at and at ~= gui() do
		if at:IsA("GuiObject") and not at.Visible then
			return false
		end
		at = at.Parent
	end
	return at ~= nil
end

local function need(name: string, under: Instance?, what: string): Instance
	for _, item in (under or gui()):GetDescendants() do
		if item.Name == name and shown(item) then
			return item
		end
	end
	error(`spaEarly: {what} is missing ({name})`)
end

-- every word on `card`, one string
local function wordsOf(card: Instance): string
	local out = {}
	for _, item in card:GetDescendants() do
		if (item:IsA("TextLabel") or item:IsA("TextButton")) and shown(item) then
			table.insert(out, item.Text)
		end
	end
	return table.concat(out, " | ")
end

local function price(card: Instance, wanted: string, old: { string })
	local text = wordsOf(card)
	if not string.find(text, `%f[%d]{wanted}%f[%D]`) then
		error(`spaEarly: {card.Name} shows no {wanted}: {text}`)
	end
	for _, was in old do
		if string.find(text, was, 1, true) then
			error(`spaEarly: {card.Name} still shows {was}: {text}`)
		end
	end
	local button = need("Action", card, `{card.Name}'s button`)
	if not button:IsA("GuiButton") then
		error(`spaEarly: {card.Name}'s Action is not a button`)
	end
end

return {
	scenes = {
		{
			"SpaEarlyNeed",
			function()
				open({}, 100)
				local card = need("build_SpaTier2", nil, "the Spa Level card")
				local count = need("Count", card, "the count")
				if not string.find(count.Text, "0/1", 1, true) then
					error(`spaEarly: the count reads "{count.Text}"`)
				end
				local text = wordsOf(card)
				for _, word in { "Counter", "Chairs", "2500", "2,500" } do
					if string.find(text, word, 1, true) then
						error(`spaEarly: the Spa Level card still says {word}: {text}`)
					end
				end
			end,
		},
		{
			"SpaEarlyBuy",
			function()
				open({ SecondTub = true }, 250)
				local card = need("build_SpaTier2", nil, "the Spa Level card")
				price(card, "250", { "2500", "2,500" })
				local count = need("Count", card, "the count")
				if not string.find(count.Text, "1/1", 1, true) then
					error(`spaEarly: the count reads "{count.Text}"`)
				end
			end,
		},
		{
			-- spaTiersFree wins: the same single need and a plain Build button, no price and no "0"
			"SpaEarlyFree",
			function()
				open({ SecondTub = true }, 0, true)
				local card = need("build_SpaTier2", nil, "the Spa Level card")
				local button = need("Action", card, "the level's button")
				for _, item in button:GetDescendants() do
					if item.Name == "Price" and shown(item) then
						error(`spaEarly: a free level shows a price, "{item.Text}"`)
					end
				end
			end,
		},
		{
			"SpaEarlyHotel",
			function()
				local rows = open({ SecondTub = true, SpaTier2 = true }, 400)
				if rows[1].id ~= "CatHotel" then
					error(`spaEarly: {rows[1].id} stands over the Cat Hotel`)
				end
				price(
					need("build_CatHotel", nil, "the Cat Hotel's row"),
					"400",
					{ "1500", "1,500" }
				)
				local text = wordsOf(need("build_SpaTier3", nil, "the Spa Level 3 card"))
				if string.find(text, "Painted", 1, true) then
					error(`spaEarly: Spa Level 3 asks for the Painted Counter first: {text}`)
				end
			end,
		},
	},
	close = function()
		free(nil)
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow").choose("Build")
	end,
}
