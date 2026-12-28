--!nocheck
-- BellsGone (issue 4744, switch bellsGone): the game with Winter Bells taken out, for a save that still held bells. Each
-- scene fails when a bell, a snow globe or a word of the event shows on it.
--   BellsGoneHud     the HUD: no bell count
--   BellsGoneSwap    the one pop up that says what the bells became
--   BellsGonePass    season 1's CatPass: Cosmetic Crates on the free track, the winter looks on the paid one
--   BellsGoneShop    the Shop's CatPass page: the five winter looks with no last day
--   BellsGoneMap     the town map: every stand but the Event Booth
--   BellsGoneCrates  the Crates window right after the last Snow Crate was opened
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local BellSwapRules = h.UIShim.require("ReplicatedStorage.Shared.BellSwapRules")
local BellViewRules = h.UIShim.require("ReplicatedStorage.Shared.BellViewRules")
local CosmeticCrateRules = h.UIShim.require("ReplicatedStorage.Shared.CosmeticCrateRules")
local CrateRules = h.UIShim.require("ReplicatedStorage.Shared.CrateRules")
local Icons = h.UIShim.require(CLIENT .. "UI.HUD.Icons")
local player = game:GetService("Players").LocalPlayer

local WORDS = { "bell", "booth", "globe", "shard", "christmas", "claim by" }
local PICTURES = { "WinterBell", "GachaGlobe", "GachaShard" }

local function start()
	for _, key in
		{
			"christmasEvent",
			"passChristmas",
			"eventBooth",
			"eventGacha",
			"snowCrate",
			"cosmeticCrates",
			"bellsGone",
			"hudDeclutter",
			"rewardPop",
			"toastCards",
			"catPass",
			"catPassPaid",
			"passLayout",
			"passPaidEarly",
			"passWear",
			"passPitch",
			"passSales",
			"shopLook",
			"noSkipRewards",
			"windowFit",
			"petAccessories",
			"wearPictures",
		}
	do
		h.flag(key, true)
	end
	for _, key in { "launchSale", "saleEnds" } do
		h.flag(key, false)
	end
	workspace:SetAttribute("ChristmasOn", false) -- as BellService leaves it
	player:SetAttribute("Bells", 1240) -- an old number: nothing may show it
	h.UI.setBells(
		BellViewRules.pill(true, false, 1240, 300, true, true),
		{ bells = "0", gift = false, rows = {}, presents = {} }
	)
end

-- Fails on a word or picture of the event on the game's own screen, and when none of `wants` is on it.
local function check(name, wants)
	h.UIShim.advance(1)
	local gui = player:FindFirstChildOfClass("PlayerGui")
	local all = {}
	for _, piece in gui:GetDescendants() do
		local shown, at = string.find(piece:GetFullName(), "Preload", 1, true) == nil, piece
		while shown and at and at ~= gui do
			if
				(at:IsA("GuiObject") and not at.Visible) or (at:IsA("ScreenGui") and not at.Enabled)
			then
				shown = false
			end
			at = at.Parent
		end
		if not shown then
			continue
		end
		if piece:IsA("TextLabel") or piece:IsA("TextButton") then
			local text = string.gsub(piece.Text, "\n", " ")
			table.insert(all, text)
			for _, word in WORDS do
				if string.find(string.lower(text), word, 1, true) then
					error(`{name}: "{text}" still shows`, 0)
				end
			end
		elseif piece:IsA("ImageLabel") and piece.Image ~= "" then
			for _, picture in PICTURES do
				if
					piece.Image == Icons.IMAGES[picture]
					and piece.ImageTransparency < 1
					and string.find(piece:GetFullName(), ".HUD.Root.", 1, true)
				then
					error(`{name}: {picture} still shows at {piece:GetFullName()}`, 0)
				end
			end
		end
	end
	local text = table.concat(all, "|")
	for _, want in wants do
		if not string.find(text, want, 1, true) then
			error(`{name}: "{want}" is missing`, 0)
		end
	end
end

local function pass(level, owned)
	local free, paid = {}, {}
	for each = 1, level - 6 do
		free[tostring(each)] = true
		paid[tostring(each)] = owned or nil
	end
	return {
		season = 1,
		daysLeft = 9,
		points = level * 100 + 40,
		level = level,
		inLevel = 40,
		free = free,
		paid = paid,
		owned = owned,
		paidOn = true,
	}
end

local function passWindow(name, level, owned, wants)
	start()
	h.UI.setPassWear(nil)
	h.UI.setCatPass(pass(level, owned), if owned then nil else 199, true)
	h.UI.open("CatPass")
	h.UIShim.advance(2)
	check(name, wants)
end

return {
	scenes = {
		{
			"BellsGoneHud",
			function()
				start()
				h.hud(true)
				check("BellsGoneHud", {})
			end,
		},
		{
			"BellsGoneSwap",
			function()
				start()
				h.hud(true)
				h.UI.toast(
					BellSwapRules.text({ crates = 16, coins = 400 }),
					"info",
					CosmeticCrateRules.ICON
				)
				check("BellsGoneSwap", { "16 Cosmetic Crates", "400 coins" })
			end,
		},
		{
			"BellsGonePass",
			function()
				passWindow("BellsGonePass", 9, false, { "Crate" })
			end,
		},
		{
			"BellsGonePassPaid",
			function()
				passWindow("BellsGonePassPaid", 15, true, { "2 crates" })
			end,
		},
		{
			"BellsGoneShop",
			function()
				start()
				h.storeTabsState(false)
				h.UI.setCatPass(pass(6, false), 199, true)
				h.UI.setStore({}, nil, true, 199, 25, nil)
				h.UI.open("Shop")
				h.UIShim.advance(2)
				h.UIShim.require(CLIENT .. "UI.ShopWindow").showTab("CatPass")
				h.UIShim.advance(3)
				check("BellsGoneShop", {})
			end,
		},
		{
			"BellsGoneMap",
			function()
				start()
				for _, key in
					{
						"townRing",
						"townMap",
						"townBoards",
						"townStall",
						"codeStall",
						"streetBoard",
						"feedbackMailbox",
						"feedback",
						"groupStand",
						"giftStand",
					}
				do
					h.flag(key, true)
				end
				h.allButtons(true)
				player:SetAttribute("TutorialDone", true)
				h.UI.setTownSpas({ { slot = 3, userId = 3, own = true } })
				h.UI.setTownCarrying(false)
				h.UI.open("TownMap")
				check("BellsGoneMap", {})
			end,
		},
		{
			"BellsGoneCrates",
			function()
				start()
				for _, key in
					{
						"pets",
						"crateWindow",
						"crateMenu",
						"crateShelf",
						"crateTypes",
						"crateKinds",
						"cratePics",
						"crateHeldFirst",
					}
				do
					h.flag(key, true)
				end
				for _, kind in CrateRules.KINDS do
					player:SetAttribute(
						CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind,
						if kind == CrateRules.SNOW_KIND then 1 else 0
					)
				end
				player:SetAttribute(CosmeticCrateRules.ATTRIBUTE, 16)
				local Shelf = h.UIShim.require(CLIENT .. "Controllers.CrateShelfController")
				Shelf.setPets({ { id = 1, kind = "Clover", star = 1 } })
				Shelf.show()
				check("BellsGoneCrates", { "Snow Crate" })
				player:SetAttribute(CrateRules.CRATE_ATTRIBUTE_PREFIX .. CrateRules.SNOW_KIND, 0)
				Shelf.setPets({
					{ id = 1, kind = "Clover", star = 1 },
					{ id = 2, kind = "Mitten", star = 1 },
				})
				h.UIShim.advance(1)
				check("BellsGoneCrates", { "All opened" })
			end,
		},
	},
	close = function()
		h.UI.closeAll()
		workspace:SetAttribute("ChristmasOn", nil)
		player:SetAttribute("Bells", nil)
		player:SetAttribute(CosmeticCrateRules.ATTRIBUTE, nil)
		h.UI.setCatPass(nil, nil, false)
	end,
}
