--!nocheck
-- CosmeticCrate (issue 4743, switch cosmeticCrates): the Cosmetic Crate in the Crates window, its roll and its place in
-- Open all, through the real controller and the player's own attributes. Each scene fails on a miss.
--   CosmeticShelf      two held, three looks owned: right after Royal, a line for each rarity, the luck, 13 looks
--   CosmeticShelfNone  none held and no look owned: the card still shows, with where it comes from in place of Open
--   CosmeticShelfDone  every look owned: coins in place of every chance, no luck line
--   CosmeticRollSpin   the crates' own roll, titled "Opening Cosmetic Crate", looks on its cards
--   CosmeticRollLand   it lands on the look the server gave
--   CosmeticRollPrize  the roll is gone and one prize pop up names the look
--   CosmeticRollCoins  a finished rarity: it lands on its coins
--   CosmeticBubble     the Bubble Crate's card with its 19 pets, beside the others
--   CosmeticBubbleOdds its chance list: the nine new pets with their chances
--   CosmeticHaul       Open all's summary: pets, looks and coins
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local Shelf = h.UIShim.require(CLIENT .. "Controllers.CrateShelfController")
local Window = h.UIShim.require(CLIENT .. "Controllers.CrateWindowController")
local CrateRules = h.UIShim.require("ReplicatedStorage.Shared.CrateRules")
local LiveFlags = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags")
local Rules = h.UIShim.require("ReplicatedStorage.Shared.CosmeticCrateRules")
local player = game:GetService("Players").LocalPlayer

local FLAGS = {
	"pets",
	"crateWindow",
	"crateMenu",
	"crateShelf",
	"crateTypes",
	"crateKinds",
	"cratePics",
	"crateOpenAll",
	"petRoll",
	"crateFlow",
	"rollBurst",
	"rewardPop",
	"toastCards",
	"petOddsRead",
	Rules.FLAG,
}

local ALL = {}
for _, look in Rules.LOOKS do
	table.insert(ALL, look.id)
end
local SOME = `{ALL[1]},{ALL[8]},{ALL[12]}`

local function check(ok, what)
	if not ok then
		error(`cosmeticCrate: {what}`, 0)
	end
end

local function gui(name)
	return player:FindFirstChildOfClass("PlayerGui"):FindFirstChild(name)
end

local function find(name)
	local layer = player:FindFirstChildOfClass("PlayerGui"):FindFirstChild("CrateShelf", true)
	return layer and layer:FindFirstChild(name, true)
end

local function says(text)
	for _, piece in player:FindFirstChildOfClass("PlayerGui"):GetDescendants() do
		if piece:IsA("TextLabel") and string.find(piece.Text, text, 1, true) then
			return true
		end
	end
	return false
end

local function open(held, owned, luck)
	for _, flag in FLAGS do
		h.flag(flag, true)
	end
	h.UI.closeAll()
	h.UI.closePop()
	if gui("CleanACat_PetRoll") then
		h.UIShim.advance(5)
		h.UI.closePop()
	end
	for _, kind in CrateRules.KINDS do
		player:SetAttribute(
			CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind,
			if kind == "normal" then 1 else 0
		)
	end
	player:SetAttribute(Rules.ATTRIBUTE, held)
	player:SetAttribute(Rules.OWNED_ATTRIBUTE, owned)
	player:SetAttribute(Rules.LUCK_ATTRIBUTE, luck)
	Shelf.setPets({ { id = 1, kind = "Clover", star = 1 } })
	Shelf.show()
	h.UIShim.advance(1)
end

local function card()
	local found = find(`Card_{Rules.KIND}`)
	check(found, "the card is missing")
	check(found:FindFirstChild("Odds", true) == nil, "an odds button on the card")
	for _, id in ALL do
		check(found:FindFirstChild(`Look_{id}`, true), `{id} is missing`)
	end
	-- in sight: the scene's picture is of this card
	local scroll = find("Shelf")
	scroll.CanvasPosition = Vector2.new(found.AbsolutePosition.X - scroll.AbsolutePosition.X, 0)
	return found
end

local function title()
	local roll = gui("CleanACat_PetRoll")
	check(roll, "no roll plays")
	return roll:FindFirstChild("Title", true).Text
end

-- Until the roll lands, never a fixed time (as in DecorRoll).
local function land()
	for _ = 1, 160 do
		if string.sub(title(), 1, 7) == "You got" then
			return
		end
		h.UIShim.advance(0.05)
	end
	error("cosmeticCrate: the roll never landed", 0)
end

return {
	scenes = {
		{
			"CosmeticShelf",
			function()
				open(2, SOME, 12)
				local found = card()
				check(
					LiveFlags.isOn("crateHeldFirst") -- then the held crates stand first
						or found.LayoutOrder == find("Card_good").LayoutOrder + 1,
					"it is not after Royal"
				)
				check(found:FindFirstChild("ChanceLegendary", true), "no Legendary chance")
				check(found:FindFirstChild("Luck", true), "no luck line")
				check(found:FindFirstChild(`Look_{ALL[1]}`, true):FindFirstChild("Tick"), "no tick")
				check(
					found:FindFirstChild(`Look_{ALL[2]}`, true):FindFirstChild("Tick") == nil,
					"a tick"
				)
			end,
		},
		{
			"CosmeticShelfNone",
			function()
				open(0, "", 20)
				card()
				check(says("Quests and gifts"), "it does not say where it comes from")
			end,
		},
		{
			"CosmeticShelfDone",
			function()
				open(3, table.concat(ALL, ","), nil)
				check(card():FindFirstChild("Luck", true) == nil, "a luck line with nothing left")
			end,
		},
		{
			"CosmeticRollSpin",
			function()
				open(2, SOME, 12)
				-- the gate's picture comes 2.5 s after this code ends: mid roll
				task.delay(1.1, function()
					Shelf.cosmeticOpened(ALL[13], SOME)
				end)
				task.delay(2.4, function()
					check(title() == `Opening {Rules.NAME}`, `the title is "{title()}"`)
					local face = gui("CleanACat_PetRoll"):FindFirstChild("Card3", true)
					check(face.Pic:FindFirstChild("Icon"), "a card has no picture")
				end)
			end,
		},
		{
			"CosmeticRollLand",
			function()
				open(2, SOME, 12)
				Shelf.cosmeticOpened(ALL[13], SOME)
				land()
				check(title() == `You got {Rules.face(ALL[13]).name}!`, `it landed on "{title()}"`)
			end,
		},
		{
			"CosmeticRollPrize",
			function()
				open(2, SOME, 12)
				Shelf.cosmeticOpened(ALL[13], SOME)
				land()
				task.delay(2, function()
					check(gui("CleanACat_PetRoll") == nil, "the roll stays up")
					check(says(`{Rules.face(ALL[13]).name} is yours!`), "no prize pop up")
				end)
			end,
		},
		{
			"CosmeticRollCoins",
			function()
				open(2, table.concat(ALL, ","), nil)
				local prize = Rules.odds(Rules.readOwned(table.concat(ALL, ",")))[1].prize
				Shelf.cosmeticOpened(prize, table.concat(ALL, ","))
				land()
				check(title() == `You got {Rules.face(prize).name}!`, `it landed on "{title()}"`)
			end,
		},
		{
			"CosmeticBubble",
			function()
				player:SetAttribute(CrateRules.LUCK_ATTRIBUTE_PREFIX .. "normal", 4)
				open(2, SOME, 12)
				local bubble = find("Card_normal")
				for _, odd in CrateRules.odds("normal") do
					check(bubble:FindFirstChild(`Pet_{odd.pet}`, true), `{odd.pet} is missing`)
				end
				check(bubble:FindFirstChild("Pet_Snowball", true), "no new pet in the Bubble Crate")
			end,
		},
		{
			"CosmeticBubbleOdds",
			function()
				open(2, SOME, 12)
				h.UI.closeAll()
				Window.show("normal")
				h.UIShim.advance(1)
				check(says("2.25%"), "no chance for the new Epics")
			end,
		},
		{
			"CosmeticHaul",
			function()
				open(4, SOME, 12)
				check(find("OpenAll").Visible, "no Open all with five crates held")
				player:SetAttribute(Rules.ATTRIBUTE, 0)
				Shelf.allOpened({
					opened = 5,
					left = 0,
					pets = { { kind = "Clover", count = 1, fresh = false } },
					decor = {},
					looks = { ALL[2], ALL[9], ALL[13] },
					coins = 1000,
				})
				h.UIShim.advance(0.5)
				for _, id in { ALL[2], ALL[9], ALL[13], "Clover", "coins" } do
					check(find("Got_" .. id), `{id} is missing`)
				end
			end,
		},
	},
	close = function()
		h.UIShim.advance(6)
		h.UI.closePop()
		h.UI.closeAll()
		for _, kind in CrateRules.KINDS do
			player:SetAttribute(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind, nil)
		end
		player:SetAttribute(CrateRules.LUCK_ATTRIBUTE_PREFIX .. "normal", nil)
		player:SetAttribute(Rules.ATTRIBUTE, nil)
		player:SetAttribute(Rules.OWNED_ATTRIBUTE, nil)
		player:SetAttribute(Rules.LUCK_ATTRIBUTE, nil)
	end,
}
