--!nocheck
-- PetsCrateBeside (issue 4052, switch crateBeside; seen at 705 x 338 while fixing the 2026-12-22 bug run's finding 4:
-- with the crates row and Fuse all both showing, the pets list was about a picture tall, a tile was cut at the
-- window's foot and its Fuse pill needed a scroll): the Pets window with three pets, three more of one kind that can
-- fuse, nine crates held and the helpers Jo and Sam hired.
--   PetsCrateBeside: fails when the first tile's Fuse pill is not whole inside the pets list's view, when the crates
--   card or Fuse all is missing, when they overlap or leave their column, or when a piece of the card leaves the card
--   or lies on another.
--   PetsCrateBesideBack: the same window, then the pets change so nothing can fuse (the card goes back to its own row
--   under the heading's place), then the switch goes off with pets to fuse again (the card keeps its own row at its
--   old sizes). Fails when the card is not in its own row at the column's width with its button at its old width.
--   PetsCrateBesideSteady (issue 4071): Pets first with no pets and three crates (it holds little, so its frame
--   leaves much room under it), then with the pets to fuse, shut and opened again. Fails when either list changes
--   height between the first frame of that open and the settled window: the spare room measured on the nearly empty
--   window was drawn under the pets list, trimmed off by the window's placement and still counted as drawn, so every
--   later open took the fill away for a frame (the lists 274 and 268, then 285 and 279 px on a notch phone).
-- A size or switch state with no Pets window is left out.
local h = ...

-- outside dev's switch state: the window's own switches and the placement chain, as dev has them
local CHAIN = {
	"hudQuick",
	"springUi",
	"windowFit",
	"windowClear",
	"windowCentre",
	"coinBand",
	"tabRowStill",
	"tabRowWide",
	"tabRowCalm",
	"tabRowFirst",
	"tabFrame",
	"tabFrameFirst",
	"windowBig",
	"windowRoom",
	"windowSteady",
	"tabRoom",
	"underBar",
	"tallTuck",
	"groupRoom",
	"tabFill",
	"roomFill",
	"fillNoLift",
	"menuEdgeFit",
	"roomEdge",
	"pets",
	"petsWindow",
	"petsTidy",
	"petSingles",
	"equipBest",
	"bestAlways",
	"petBreakdown",
	"petOneLine",
	"petPerks",
	"bigSteps",
	"rarityLadder",
	"slotPics",
	"petsRead",
	"petFit",
	"petsRoomy",
	"petsFill",
	"crateMenu",
	"crateBuyRow",
	"crateOpenNow",
	"crateBang",
	"fuseShow",
	"fuseSoft",
	"fuseAll",
	"petTileClear",
	"slotsFill",
	"crateBeside",
}

local KINDS = { "Midas", "Ooze", "Angler", "Dragon", "King" }

-- the open Pets window's two columns, or nil
local function columnsOf()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == "Pets" and piece:IsA("GuiObject") and piece.Visible then
			local holder = piece:FindFirstChild("Holder")
			local card = holder and holder:FindFirstChild("Card")
			local columns = card and card:FindFirstChild("Columns", true)
			if columns and columns:FindFirstChild("Own") and columns:FindFirstChild("Slots") then
				return columns
			end
		end
	end
	return nil
end

local function left(piece)
	return piece.AbsolutePosition.X
end

local function right(piece)
	return piece.AbsolutePosition.X + piece.AbsoluteSize.X
end

local function top(piece)
	return piece.AbsolutePosition.Y
end

local function foot(piece)
	return piece.AbsolutePosition.Y + piece.AbsoluteSize.Y
end

local function overlap(a, b)
	return left(a) < right(b) - 0.5
		and left(b) < right(a) - 0.5
		and top(a) < foot(b) - 0.5
		and top(b) < foot(a) - 0.5
end

local function fail(text, ...)
	error("crateBeside: " .. string.format(text, ...), 0)
end

local function pets(many, fuse)
	local out = { { id = 1, kind = "Icicle", star = 1, slot = "player" } }
	for id = 2, many do
		table.insert(out, { id = id, kind = KINDS[(id % #KINDS) + 1], star = 1 })
	end
	if fuse then
		for id = many + 1, many + 3 do
			table.insert(out, { id = id, kind = "Clover", star = 1 })
		end
	end
	return out
end

-- sets the save's pets and crates and opens the window, not yet stepped; `none` for a save with no pet at all
local function open(crates, fuse, none)
	local devState = game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_windowRoom")
		== true
	h.hud(true)
	if not devState then
		for _, name in CHAIN do
			h.flag(name, true)
		end
	end
	h.UI.closeAll()
	h.UIShim.advance(1.5)
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window").forget()
	h.UI.setPets(
		if none then {} else pets(3, fuse),
		if none then {} else { Jo = true, Sam = true },
		false
	)
	h.UI.setPetCrates("normal", crates)
	h.UI.open("Pets")
end

-- the crates card, wherever it stands in the left column, and the pieces the checks read
local function pieces(columns)
	local own = columns:FindFirstChild("Own")
	local head = own:FindFirstChild("Head")
	local card = own:FindFirstChild("Crates", true)
	return own, head, card, head and head:FindFirstChild("FuseAll"), own:FindFirstChild("List")
end

local function check()
	local columns = columnsOf()
	if columns == nil then
		return -- this size or state has no Pets window
	end
	local own, head, card, fuseAll, list = pieces(columns)
	if card == nil or not card.Visible then
		fail("the crates card does not show with nine crates held")
	end
	if fuseAll == nil or not fuseAll.Visible or not head.Visible then
		fail("Fuse all does not show with three Clovers to fuse")
	end
	for what, piece in { ["the crates card"] = card, ["Fuse all"] = fuseAll } do
		if left(piece) < left(own) - 0.5 or right(piece) > right(own) + 0.5 then
			fail(
				"%s leaves its column: %.1f to %.1f in a column from %.1f to %.1f",
				what,
				left(piece),
				right(piece),
				left(own),
				right(own)
			)
		end
		if foot(piece) > top(list) + 0.5 then
			fail("%s ends %.1f px under the top of the pets list", what, foot(piece) - top(list))
		end
	end
	if overlap(card, fuseAll) then
		fail("the crates card lies on Fuse all")
	end
	-- the card's own pieces: each inside the card, none on another
	local inside = {}
	for _, name in { "Pic", "Line", "Info", "LookInside" } do
		local piece = card:FindFirstChild(name)
		if piece and piece.Visible then
			if
				left(piece) < left(card) - 0.5
				or right(piece) > right(card) + 0.5
				or top(piece) < top(card) - 0.5
				or foot(piece) > foot(card) + 0.5
			then
				fail("the card's %s leaves the card", name)
			end
			for _, other in inside do
				if overlap(piece, other) then
					fail("the card's %s lies on its %s", name, other.Name)
				end
			end
			table.insert(inside, piece)
		end
	end
	local line = card:FindFirstChild("Line")
	if line == nil or not line.Visible or not string.find(line.Text, "9", 1, true) then
		fail("the card does not say its nine crates")
	end
	if line.TextBounds.X > line.AbsoluteSize.X + 0.5 then
		fail(
			'the count "%s" is %.1f px wide in a room of %.1f px',
			line.Text,
			line.TextBounds.X,
			line.AbsoluteSize.X
		)
	end
	-- the first pet that can fuse: its tile down to the Fuse pill, whole inside the list's view
	local pill = nil
	for _, tile in list:GetChildren() do
		local fuse = tile:IsA("GuiObject") and tile:FindFirstChild("Fuse")
		if fuse and fuse.Visible and (pill == nil or top(fuse) < top(pill)) then
			pill = fuse
		end
	end
	if pill == nil then
		fail("no tile shows a Fuse pill with three Clovers held")
	end
	if top(pill) < top(list) - 0.5 or foot(pill) > foot(list) + 0.5 then
		fail(
			"the first tile's Fuse pill ends %.1f px under the pets list's view (list %.1f px tall): fusing needs a scroll",
			foot(pill) - foot(list),
			list.AbsoluteSize.Y
		)
	end
end

-- the card in its own row: a child of the column, as wide as the column less its inset, its button at its old width
local function checkBack(what)
	local columns = columnsOf()
	if columns == nil then
		return
	end
	local own, _, card = pieces(columns)
	if card == nil or not card.Visible then
		fail("%s: the crates card does not show with nine crates held", what)
	end
	if card.Parent ~= own then
		fail("%s: the crates card is still in the heading row", what)
	end
	if card.Size.X.Scale ~= 1 then
		fail("%s: the crates card is not as wide as its column", what)
	end
	local button = card:FindFirstChild("LookInside")
	if button.Size.X.Offset ~= 132 or button.Size.Y.Offset ~= -10 then
		fail(
			"%s: the card's button is %d wide and %d under the card's height, not 132 and -10",
			what,
			button.Size.X.Offset,
			button.Size.Y.Offset
		)
	end
	local line = card:FindFirstChild("Line")
	if not string.find(line.Text, "crates to open", 1, true) then
		fail('%s: the card says "%s", not its line of words', what, line.Text)
	end
	local info = card:FindFirstChild("Info")
	if info.Visible and (overlap(info, button) or overlap(info, line)) then
		fail("%s: the card's i lies on its button or its words", what)
	end
end

-- hands the window back as it was found (see PetsSlotsFill.luau: every scene of the gate shares one client)
local function tidy()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == "Pets" and piece:IsA("GuiObject") then
			local holder = piece:FindFirstChild("Holder")
			local card = holder and holder:FindFirstChild("Card")
			if card and card:IsA("GuiObject") then
				card.Size = UDim2.fromOffset(card.Size.X.Offset, 0)
				for _, list in card:GetDescendants() do
					if list:IsA("ScrollingFrame") then
						list.CanvasPosition = Vector2.zero
					end
				end
			end
		end
	end
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window").forget()
end

return {
	scenes = {
		{
			"PetsCrateBeside",
			function()
				open(9, true)
				h.UIShim.advance(1.2)
				check()
			end,
		},
		{
			"PetsCrateBesideBack",
			function()
				open(9, true)
				h.UIShim.advance(1.2)
				if columnsOf() == nil then
					return
				end
				-- nothing left to fuse: no Fuse all, so the card takes its own row again
				h.UI.setPets(pets(3, false), { Jo = true, Sam = true }, false)
				h.UIShim.advance(1.2)
				checkBack("with nothing to fuse")
				if game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_crateBeside") then
					return -- dev's switch state keeps the switch on
				end
				-- the switch goes off while the window is open, with pets to fuse again
				h.UI.setPets(pets(3, true), { Jo = true, Sam = true }, false)
				h.UIShim.advance(0.5)
				h.flag("crateBeside", false)
				h.UI.setPets(pets(3, true), { Jo = true, Sam = true }, false)
				h.UIShim.advance(1.2)
				checkBack("with the switch off")
			end,
		},
		{
			"PetsCrateBesideSteady",
			function()
				open(3, false, true)
				h.UIShim.advance(1)
				open(9, true)
				h.UIShim.advance(1.2)
				if columnsOf() == nil then
					return
				end
				h.UI.closeAll()
				h.UIShim.advance(1.5)
				h.UI.open("Pets")
				-- both lists' set heights (design px) from the first frame on
				local seen = {}
				for _, step in { 0.02, 0.03, 0.05, 0.1, 0.2, 1 } do
					h.UIShim.advance(step)
					local columns = columnsOf()
					if columns == nil then
						return
					end
					table.insert(seen, {
						columns.Own:FindFirstChild("List").Size.Y.Offset,
						columns.Slots:FindFirstChild("List").Size.Y.Offset,
					})
				end
				local last = seen[#seen]
				for index = 1, #seen - 1 do
					local one = seen[index]
					if math.abs(one[1] - last[1]) > 0.5 or math.abs(one[2] - last[2]) > 0.5 then
						local all = {}
						for _, each in seen do
							table.insert(all, string.format("%.4g and %.4g", each[1], each[2]))
						end
						fail(
							"the lists changed height while the window popped in, after an open with no pets: %s",
							table.concat(all, " | ")
						)
					end
				end
				check()
			end,
		},
	},
	close = function()
		h.UI.setPetCrates(nil, 0)
		h.UI.setPets({}, {}, false)
		tidy()
	end,
}
