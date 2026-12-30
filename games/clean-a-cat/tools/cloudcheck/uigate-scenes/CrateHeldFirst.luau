--!nocheck
-- CrateHeldFirst (issue 4698, switch crateHeldFirst; Derek 2026-12-25: "always have crates that you have qty of brought
-- to first slots so you can claim them easier instead of scrolling and crate menu always opens on first slots and can
-- click arrow to go right"). The real controller, its cards from the player's own attributes. Each scene fails on a miss.
--   CrateHeldFirst       only a Gift Crate held, the last kind: it stands in the first slot, whole in view
--   CrateHeldFirstSome   a Royal and a Decor Crate held: first and second, the rest in their usual order
--   CrateHeldFirstBack   moved right with the arrow, shut and opened again: back at the first slots
--   CrateHeldFirstKeeps  the Gift Crate runs out while the window is open: its card keeps its slot and the row its
--                        place; it goes with the next open
--   CrateHeldFirstPad    (padStart, issue 5127) a controller starts on Open all, else the first card's Open, not a side arrow
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local Shelf = h.UIShim.require(CLIENT .. "Controllers.CrateShelfController")
local CrateRules = h.UIShim.require("ReplicatedStorage.Shared.CrateRules")
local DecorCrateRules = h.UIShim.require("ReplicatedStorage.Shared.DecorCrateRules")
local player = game:GetService("Players").LocalPlayer

local FLAGS = {
	"pets",
	"crateWindow",
	"crateMenu",
	"crateShelf",
	"crateTypes",
	"crateKinds",
	"cratePics",
	"decorCrates",
	"shelfShow",
	"shelfWhole",
	"edgeRoom",
	"openRoom",
	"shelfPages",
	"crateHeldFirst",
}
local PETS = { { id = 1, kind = "Clover", star = 1 } }

local function check(ok, what)
	if not ok then
		error(`crateHeldFirst: {what}`, 0)
	end
end

local function piece(name)
	return h.UI.windowFrame("CrateShelf"):FindFirstChild(name, true)
end

local function hold(counts, decor)
	for _, kind in CrateRules.KINDS do
		player:SetAttribute(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind, counts[kind] or 0)
	end
	player:SetAttribute(DecorCrateRules.ATTRIBUTE, decor or 0)
end

local function open()
	Shelf.show()
	h.UIShim.advance(1)
end

local function start(counts, decor)
	for _, flag in FLAGS do
		h.flag(flag, true)
	end
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_oneLookCrate", false) -- dev has it on: no Decor Crate then
	h.UI.closeAll()
	h.UIShim.advance(0.5)
	hold(counts, decor)
	player:SetAttribute(DecorCrateRules.POOL_ATTRIBUTE, "FishTank,Chandelier")
	Shelf.setPets(PETS)
	open()
end

-- the cards' kinds, left to right as drawn; the Cosmetic Crate, always in the row with its switch on, has scenes of its
-- own (CosmeticCrate.luau)
local function order()
	local cards = {}
	for _, card in piece("Shelf"):GetChildren() do
		if
			card:IsA("GuiObject")
			and card:GetAttribute("Kind")
			and card:GetAttribute("Kind") ~= "cosmetic"
		then
			table.insert(cards, card)
		end
	end
	table.sort(cards, function(a, b)
		return a.AbsolutePosition.X < b.AbsolutePosition.X
	end)
	local kinds = {}
	for _, card in cards do
		table.insert(kinds, card:GetAttribute("Kind"))
	end
	return table.concat(kinds, " ")
end

local function inside(card)
	local row = piece("Shelf")
	return card.AbsolutePosition.X >= row.AbsolutePosition.X - 1
		and card.AbsolutePosition.X + card.AbsoluteSize.X
			<= row.AbsolutePosition.X + row.AbsoluteSize.X + 1
end

return {
	scenes = {
		{
			"CrateHeldFirst",
			function()
				start({ gift = 1 })
				check(order() == "gift normal garden good decor", `the row is {order()}`)
				check(inside(piece("Card_gift")), "the held crate is not in view")
			end,
		},
		{
			"CrateHeldFirstSome",
			function()
				start({ good = 2 }, 1)
				check(order() == "good decor normal garden", `the row is {order()}`)
			end,
		},
		{
			"CrateHeldFirstBack",
			function()
				start({ gift = 1, star = 1 })
				local right = piece("PageRight")
				check(
					right and right:GetAttribute("CanGo") == true,
					"six crates and no arrow right"
				)
				h.UIShim.fire(h.UIShim.eventOf(right, "Activated"))
				h.UIShim.advance(1.6)
				check(piece("Shelf").CanvasPosition.X > 1, "the arrow does not move the row")
				check(piece("PageLeft"):GetAttribute("CanGo") == true, "no arrow back")
				h.UI.close("CrateShelf")
				h.UIShim.advance(0.5)
				open()
				check(piece("Shelf").CanvasPosition.X == 0, "it opened where it was left")
				check(inside(piece("Card_star")), "the first crate is not in view")
				check(
					piece("PageLeft"):GetAttribute("CanGo") == false,
					"the left arrow is not grey"
				)
			end,
		},
		{
			"CrateHeldFirstKeeps",
			function()
				start({ gift = 1, garden = 1 })
				local was = "garden gift normal good decor"
				check(order() == was, `the row is {order()}`)
				hold({})
				Shelf.setPets(PETS)
				h.UIShim.advance(0.5)
				check(order() == was, `a crate ran out and the row is {order()}`)
				check(piece("Card_gift"):GetAttribute("Count") == 0, "the count did not change")
				h.UI.close("CrateShelf")
				h.UIShim.advance(0.5)
				open()
				check(order() == "normal garden good decor", `opened again the row is {order()}`)
				start({ gift = 1, garden = 1 })
				hold({ gift = 1 })
				Shelf.setPets(PETS) -- the picture: the Garden Crate ran out in the first slot
			end,
		},
		{
			"CrateHeldFirstPad",
			function()
				local GuiService = game:GetService("GuiService")
				local UIS = game:GetService("UserInputService")
				local was = UIS.PreferredInput
				for _, key in { "gamepadNav", "padKeep", "gamepadSafeBuy", "padStart" } do
					h.flag(key, true)
				end
				GuiService.SelectedObject = nil
				UIS.PreferredInput = Enum.PreferredInput.Gamepad
				start({ star = 1 })
				local at = GuiService.SelectedObject
				GuiService.SelectedObject = nil
				UIS.PreferredInput = was
				check(piece("PageRight"), "no side arrow on this shelf")
				check(
					at
						and (
							at.Name == "OpenAll"
							or at.Name == "Open" and at:IsDescendantOf(piece("Card_star"))
						),
					`a controller starts on {at and at.Name}, not on Open all or the first Open`
				)
			end,
		},
	},
	close = function()
		hold({}, nil)
		for _, kind in CrateRules.KINDS do
			player:SetAttribute(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind, nil)
		end
		player:SetAttribute(DecorCrateRules.ATTRIBUTE, nil)
		player:SetAttribute(DecorCrateRules.POOL_ATTRIBUTE, nil)
		h.UI.closeAll()
	end,
}
