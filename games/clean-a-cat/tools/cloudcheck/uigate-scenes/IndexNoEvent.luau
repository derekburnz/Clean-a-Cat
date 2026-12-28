--!nocheck
-- IndexNoEvent (issue 4745, switch indexNoEvent): the old event pets and looks in the Index's normal lists, while the
-- event still runs. Each scene fails on an event header, colour name or word, on a missing item, and on a wrong chance.
--   IndexNoEventPets      no event pet owned: the Epic pets with Jingle's popout, "Bubble Crate 2.25%"
--   IndexNoEventPetsRare  one owned: Frost found among the Rare pets
--   IndexNoEventLooks     no look owned: all 13 as "?" cards, the big star's popout with its chance
--   IndexNoEventLooksOwned  three owned: the Snow goggles' popout in Accessories, its chance grown
local h = ...

local CrateRules = h.UIShim.require("ReplicatedStorage.Shared.CrateRules")
local Crate = h.UIShim.require("ReplicatedStorage.Shared.CosmeticCrateRules")
local player = game:GetService("Players").LocalPlayer
local WORDS = { "event", "winter bells", "globe", "advent", "snow crate", "not random" }

local function check(ok, what)
	if not ok then
		error(`indexNoEvent: {what}`, 0)
	end
end

local function layer()
	return player:FindFirstChildOfClass("PlayerGui"):FindFirstChild("IndexTabs", true)
end

local function base(owned)
	h.hud(true)
	h.UI.setCoins(999999)
	for _, name in
		{
			"catIndexWindow",
			"indexTabs",
			"indexOdds",
			"indexOneList",
			"indexLegend",
			"pets",
			"crateTypes",
			"crateKinds",
			"snowCrate",
			"eventGacha",
			"passWear",
			"cosmeticCrates",
			"indexNoEvent",
		}
	do
		h.flag(name, true)
	end
	workspace:SetAttribute("ChristmasOn", true)
	local wear = { owned = { outfit = {}, theme = {}, face = {}, back = {} }, on = {} }
	for _, id in owned do
		table.insert(wear.owned[Crate.lookOf(id).kind], id)
	end
	player:SetAttribute(Crate.OWNED_ATTRIBUTE, table.concat(owned, ","))
	h.UI.setPassWear(wear)
	h.UI.setIndex(h.indexEntries(), {}, 2)
	h.UI.open("CatIndex")
end

-- Whether `piece` and everything round it is shown: the other layout's side panel is kept, hidden, with older words.
local function shown(piece)
	while piece and not piece:IsA("LayerCollector") do
		if piece:IsA("GuiObject") and not piece.Visible then
			return false
		end
		piece = piece.Parent
	end
	return true
end

-- No event block or word shown anywhere in the window, and every card of `ids` in it.
local function normal(ids)
	local window = layer()
	check(window:FindFirstChild("HeadEvent", true) == nil, "an event header")
	check(window:FindFirstChild("JumpEvent", true) == nil, "an event legend button")
	for _, piece in window:GetDescendants() do
		if piece:IsA("TextLabel") and shown(piece) then
			local text = string.lower(string.gsub(piece.Text, "%s+", " "))
			for _, word in WORDS do
				check(string.find(text, word, 1, true) == nil, `"{piece.Text}" is shown`)
			end
		end
	end
	for _, id in ids do
		check(window:FindFirstChild(id, true), `{id} is missing`)
	end
end

local function pop(chance, where)
	local window = layer():FindFirstChild("PopCard", true)
	local shown = window:FindFirstChild("Chance", true).Text
	check(shown == chance, `the chance reads "{shown}", not "{chance}"`)
	shown = window:FindFirstChild("Where", true).Text
	check(string.find(shown, where, 1, true), `it comes from "{shown}"`)
end

local function oldPets()
	local out = { "Jingle" }
	for _, names in CrateRules.TYPE_PETS.snow do
		for _, pet in names do
			table.insert(out, pet)
		end
	end
	return out
end

local function looks()
	local out = {}
	for _, look in Crate.LOOKS do
		table.insert(out, `{look.kind}:{look.id}`)
	end
	return out
end

return {
	scenes = {
		{
			"IndexNoEventPets",
			function()
				base({})
				h.UI.setPets({ { id = 1, kind = "Clover", star = 1 } }, {}, false)
				h.UI.showIndexTab("Pets", "Epic", "Jingle")
				normal(oldPets())
				pop("Bubble Crate 2.25%", "crate")
			end,
		},
		{
			"IndexNoEventPetsRare",
			function()
				base({})
				h.UI.setPets({ { id = 1, kind = "Frost", star = 1 } }, {}, false)
				h.UI.showIndexTab("Pets", "Rare", "Frost")
				normal(oldPets())
				pop("Bubble Crate 4.5%", "crate")
			end,
		},
		{
			"IndexNoEventLooks",
			function()
				base({})
				h.UI.showIndexTab("Cosmetics", "Spa looks", "theme:AdventStar")
				normal(looks())
				pop("Cosmetic Crate 3%", "Cosmetic Crates")
			end,
		},
		{
			"IndexNoEventLooksOwned",
			function()
				base({ "SantaHat", "Wreath", "AdventStar" })
				h.UI.showIndexTab("Cosmetics", "Accessories", "face:SnowGoggles")
				normal(looks())
				pop("Cosmetic Crate 14%", "Cosmetic Crates")
			end,
		},
	},
	close = function()
		workspace:SetAttribute("ChristmasOn", nil)
		player:SetAttribute(Crate.OWNED_ATTRIBUTE, nil)
	end,
}
