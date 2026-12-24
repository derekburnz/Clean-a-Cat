--!nocheck
-- ShelfPages (issue 4290, switch shelfPages; Derek 2026-12-24: "gift crate goal is hard to see because its on the
-- right maybe make side arrows like the battlepass to click along it with a yellow arrow pointing there inside the menu
-- for this step"). On the goal "Open 1 crate" with only a Gift Crate held, the last card of the row. Each scene fails
-- (a script error, which the gate counts) on a miss.
--   ShelfPagesPets   the Pets window open: the yellow arrow is on the crates row's button
--   ShelfPages       the Crates window open: whole cards only, both side arrows a tap's size, the left one grey, and
--                    the yellow arrow on the right one
--   ShelfPagesEnd    taps on the right arrow bring the Gift Crate whole into view, the row ends there (the right arrow
--                    grey), and the yellow arrow moves to its Open; the left arrow leads back to the first card
--   ShelfPagesCalm   no yellow arrow on another goal, none with no crate held
--   ShelfPagesFew    a row that fits has no side arrows, and the yellow arrow is on Open at once
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local GuideArrow = h.UIShim.require(CLIENT .. "UI.GuideArrow")
local Guide = h.UIShim.require(CLIENT .. "Controllers.GuideController")
local CrateShelfRules = h.UIShim.require("ReplicatedStorage.Shared.CrateShelfRules")
local CrateGoalRules = h.UIShim.require("ReplicatedStorage.Shared.CrateGoalRules")
local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
local player = game:GetService("Players").LocalPlayer

local FLAGS = {
	"pets",
	"petsWindow",
	"crateWindow",
	"crateMenu",
	"crateOpenNow",
	"crateShelf",
	"crateTypes",
	"crateKinds",
	"cratePics",
	"snowCrate",
	"shelfReady",
	"shelfShow",
	"shelfWhole",
	"edgeRoom",
	"openRoom",
	"goArrow",
	"crateGoal",
	"arrowClear",
	"shelfPages",
}

local function cards(counts, snow)
	return CrateShelfRules.cards({
		counts = counts,
		owned = { Clover = true },
		luck = { normal = 9, garden = 10, good = 10, snow = 10 },
		canBuy = true,
		types = true,
		kinds = true,
		snowEvent = snow,
		isOn = function()
			return true
		end,
	})
end

local function goalAt(id)
	for index, which in GuideRules.VARIETY do
		if which.id == id then
			return GuideRules.VARIETY_BASE + index
		end
	end
	error(`ShelfPages: no goal {id}`, 0)
end

local function check(ok, what)
	if not ok then
		error(`shelfPages: {what}`, 0)
	end
end

local function shelf()
	return h.UI.windowFrame("CrateShelf")
end

local function piece(name)
	return shelf():FindFirstChild(name, true)
end

local ran = false -- one of these scenes ran and is not cleared away yet

-- the crates in `counts` held, on the goal to open one, the window `name` open
local function start(name, counts, snow, goal)
	ran = true
	h.hud(true)
	for _, flag in FLAGS do
		h.flag(flag, true)
	end
	h.UI.closeAll()
	GuideArrow.point(nil)
	h.UIShim.advance(0.5)
	player:SetAttribute("Crates_gift", counts.gift or 0)
	player:SetAttribute(GuideRules.READY_ATTRIBUTE, nil)
	player:SetAttribute(GuideRules.COUNT_ATTRIBUTE, 0)
	player:SetAttribute(GuideRules.AT_ATTRIBUTE, goal or goalAt(CrateGoalRules.STEP))
	h.UI.setPetCrates(if counts.gift then "gift" else nil, counts.gift or 0)
	h.UI.setCrateShelf(cards(counts, snow))
	h.UI.open(name)
	h.UIShim.advance(1)
	Guide.check()
	h.UIShim.advance(0.6) -- the arrow reads the screen and takes its place
end

local function inside(card)
	local row = piece("Shelf")
	return card.AbsolutePosition.X >= row.AbsolutePosition.X - 1
		and card.AbsolutePosition.X + card.AbsoluteSize.X
			<= row.AbsolutePosition.X + row.AbsoluteSize.X + 1
end

-- every card is whole in view or whole out of it
local function whole()
	local row = piece("Shelf")
	local from, to = row.AbsolutePosition.X, row.AbsolutePosition.X + row.AbsoluteSize.X
	for _, card in row:GetChildren() do
		if card:IsA("GuiObject") and not inside(card) then
			local left, right =
				card.AbsolutePosition.X, card.AbsolutePosition.X + card.AbsoluteSize.X
			check(right <= from + 1 or left >= to - 1, `{card.Name} is cut at the row's edge`)
		end
	end
end

local function tap(button)
	h.UIShim.fire(h.UIShim.eventOf(button, "Activated"))
	h.UIShim.advance(1.6)
	Guide.check()
	h.UIShim.advance(0.6)
end

local function atEnd()
	start("CrateShelf", { gift = 1 }, true)
	for _ = 1, 5 do
		if piece("PageRight"):GetAttribute("CanGo") then
			tap(piece("PageRight"))
			whole()
		end
	end
end

return {
	scenes = {
		{
			"ShelfPagesPets",
			function()
				start("Pets", { gift = 1 }, true)
				local button = h.UI.windowFrame("Pets"):FindFirstChild("LookInside", true)
				check(GuideArrow.pointed() == button, "no arrow on the Pets window's crates row")
			end,
		},
		{
			"ShelfPages",
			function()
				start("CrateShelf", { gift = 1 }, true)
				local left, right = piece("PageLeft"), piece("PageRight")
				check(left and right, "five crates and no side arrows")
				check(right:GetAttribute("CanGo") == true, "the right arrow is grey at the start")
				check(
					left:GetAttribute("CanGo") == false,
					"the left arrow is not grey at the start"
				)
				check(not inside(piece("Card_gift")), "the Gift Crate shows without a tap")
				whole()
				check(GuideArrow.pointed() == right, "the yellow arrow is not on the right arrow")
			end,
		},
		{
			"ShelfPagesEnd",
			function()
				atEnd()
				check(inside(piece("Card_gift")), "the Gift Crate is not whole in view at the end")
				check(piece("PageRight"):GetAttribute("CanGo") == false, "more after the last card")
				local open = piece("Card_gift"):FindFirstChild("Open", true)
				check(
					GuideArrow.pointed() == open,
					"the yellow arrow is not on the Gift Crate's Open"
				)
				for _ = 1, 5 do
					if piece("PageLeft"):GetAttribute("CanGo") then
						tap(piece("PageLeft"))
					end
				end
				check(inside(piece("Card_normal")), "the left arrow does not lead back")
				check(GuideArrow.pointed() == piece("PageRight"), "the arrow did not turn back")
				atEnd() -- the picture: the Gift Crate and its arrow
			end,
		},
		{
			"ShelfPagesCalm",
			function()
				start("CrateShelf", { gift = 1 }, true, goalAt("findGift"))
				check(GuideArrow.pointed() == nil, "a yellow arrow on another goal")
				start("CrateShelf", {}, true)
				check(GuideArrow.pointed() == nil, "a yellow arrow with no crate held")
			end,
		},
		{
			"ShelfPagesFew",
			function()
				start("CrateShelf", { normal = 1 }, false)
				player:SetAttribute("Crates_normal", 1)
				Guide.check()
				h.UIShim.advance(0.6)
				if piece("PageRight") == nil then
					local open = piece("Card_normal"):FindFirstChild("Open", true)
					check(
						GuideArrow.pointed() == open,
						"no yellow arrow on the Bubble Crate's Open"
					)
				end
				whole()
			end,
		},
	},
	close = function()
		-- the gate calls this after every scene there is: clearing the Pets card then took the fill on record away from
		-- a window that still had it drawn, and its list came up a few px short on a later open (issue 4335)
		if not ran then
			return
		end
		ran = false
		h.UI.closeAll()
		for _, name in
			{
				"Crates_gift",
				"Crates_normal",
				GuideRules.READY_ATTRIBUTE,
				GuideRules.COUNT_ATTRIBUTE,
				GuideRules.AT_ATTRIBUTE,
			}
		do
			player:SetAttribute(name, nil)
		end
		Guide.check()
		GuideArrow.point(nil)
		-- the Pets window with no pets leaves room on its card, which a later scene's Pets window would fill.
		-- Cleared before setPetCrates draws the window again, so what it draws and what is on record agree
		local card = h.UI.windowFrame("Pets"):FindFirstChild("Card", true)
		card.Size = UDim2.fromOffset(card.Size.X.Offset, 0)
		card:SetAttribute("FillSpare", nil)
		card:SetAttribute("FillUsed", nil)
		h.UIShim.require(CLIENT .. "UI.Window").forget()
		h.UI.setPetCrates(nil, 0)
		h.UI.setCrateShelf({})
	end,
}
