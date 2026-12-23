--!nocheck
-- PetsSlotsFill (issue 3880, switch slotsFill; the bug run of 2026-12-22 on a 705 x 338 phone: the Pets window's
-- right column "shows one row and a white gap under it. Only You is seen, and the helpers need a scroll nobody would
-- guess"): the Pets window with the helpers Jo and Sam hired and a pet with You.
--   PetsSlotsFill: three pets, three of one more (Fuse all shows) and nine crates held (the crates row shows).
--   PetsSlotsFillPlain: three pets, nothing to fuse, no crate.
--   PetsSlotsFillMany: thirty pets, Fuse all and the crates row.
--   PetsSlotsFillNone: no pet at all (no Equip Best, "No pets yet" in the list's place) and the crates row.
--   PetsSlotsFillPop: the first one opened a second time; both lists keep one height from the first frame to the
--   settled window (issue 3280).
-- Each fails (a script error, which the gate counts) when the slot list has rows out of sight while its column ends
-- more than 2 px above the columns' foot (the blank band) or the card ends more than 8 px above the room's foot (room
-- the rows could have), or when fewer than two whole rows (You and a helper) stand in its view. A size or switch
-- state with no Pets window is left out.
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
	"fuseShow",
	"fuseSoft",
	"fuseAll",
	"petTileClear",
	"slotsFill",
}

local KINDS = { "Midas", "Ooze", "Angler", "Dragon", "King" }

-- the open Pets window's two columns, its card and its layer (the room under the top bar), or nil
local function columnsOf()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == "Pets" and piece:IsA("GuiObject") and piece.Visible then
			local holder = piece:FindFirstChild("Holder")
			local card = holder and holder:FindFirstChild("Card")
			local columns = card and card:FindFirstChild("Columns", true)
			if columns and columns:FindFirstChild("Own") and columns:FindFirstChild("Slots") then
				return columns, card, piece
			end
		end
	end
	return nil
end

local function foot(piece)
	return piece.AbsolutePosition.Y + piece.AbsoluteSize.Y
end

-- sets the save's pets and crates and opens the window, not yet stepped
local function open(many, crates, fuse)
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
	local pets = if many > 0 then { { id = 1, kind = "Icicle", star = 1, slot = "player" } } else {}
	for id = 2, many do
		table.insert(pets, { id = id, kind = KINDS[(id % #KINDS) + 1], star = 1 })
	end
	if fuse then
		for id = many + 1, many + 3 do
			table.insert(pets, { id = id, kind = "Clover", star = 1 })
		end
	end
	h.UI.setPets(pets, { Jo = true, Sam = true }, false)
	h.UI.setPetCrates("normal", crates)
	h.UI.open("Pets")
end

local function check(what)
	local columns, card, layer = columnsOf()
	if columns == nil then
		return -- this size or state has no Pets window
	end
	local slots = columns:FindFirstChild("Slots")
	local list = slots:FindFirstChild("List")
	local top, bottom = list.AbsolutePosition.Y, foot(list)
	local rows, whole, hidden = 0, 0, 0
	for _, row in list:GetChildren() do
		if row:IsA("GuiObject") and row.Visible then
			rows += 1
			if row.AbsolutePosition.Y >= top - 0.5 and foot(row) <= bottom + 0.5 then
				whole += 1
			elseif foot(row) > bottom + 0.5 then
				hidden += 1
			end
		end
	end
	if rows < 3 then
		error(`slotsFill: {what}: the slot list drew {rows} rows, the scene checks nothing`, 0)
	end
	local band = foot(columns) - foot(slots)
	if hidden > 0 and band > 2 then
		error(
			string.format(
				"slotsFill: %s: %d of %d slot rows are cut or out of sight with a blank band of %.1f px under the column (list %.1f px tall)",
				what,
				hidden,
				rows,
				band,
				list.AbsoluteSize.Y
			),
			0
		)
	end
	local spare = foot(layer) - foot(card)
	if hidden > 0 and spare > 8 then
		error(
			string.format(
				"slotsFill: %s: %d of %d slot rows are cut or out of sight while the card ends %.1f px above the room's foot (list %.1f px tall)",
				what,
				hidden,
				rows,
				spare,
				list.AbsoluteSize.Y
			),
			0
		)
	end
	if whole < 2 then
		error(
			string.format(
				"slotsFill: %s: only %d whole slot row in view (list %.1f px tall), a helper's row needs a scroll",
				what,
				whole,
				list.AbsoluteSize.Y
			),
			0
		)
	end
end

local function scene(what, many, crates, fuse)
	return function()
		open(many, crates, fuse)
		h.UIShim.advance(1.2)
		check(what)
	end
end

-- both lists' set heights (design px), or nil with no window
local function heights()
	local columns = columnsOf()
	if columns == nil then
		return nil
	end
	local left = columns.Own:FindFirstChild("List")
	local right = columns.Slots:FindFirstChild("List")
	return {
		if left and left.Visible then left.Size.Y.Offset else 0,
		right.Size.Y.Offset,
	}
end

-- Every scene of the gate shares one client, and these scenes open Pets under windowFit and tabFrame: the window's
-- card keeps the frame height it was given after the switches go back off, and a list keeps the place it was
-- scrolled to. A later Pets scene without those switches then drew its card too tall for the room and shrank
-- (PetTileClear at ipadmini: buttons 42.7 px, issue 3895). So the file hands the window back as it found it: the
-- card at its own height, the lists at their top, nothing remembered.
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
		{ "PetsSlotsFill", scene("crates and Fuse all", 3, 9, true) },
		{ "PetsSlotsFillPlain", scene("no crates", 3, 0, false) },
		{ "PetsSlotsFillMany", scene("thirty pets", 30, 9, true) },
		{ "PetsSlotsFillNone", scene("no pets", 0, 9, false) },
		{
			"PetsSlotsFillPop",
			function()
				-- opened once and settled, then again: the fill of a first open after the pets changed is a pass late
				open(3, 9, true)
				h.UIShim.advance(1.2)
				if columnsOf() == nil then
					return
				end
				h.UI.closeAll()
				h.UIShim.advance(1.5)
				h.UI.open("Pets")
				local seen = {}
				for _, step in { 0.02, 0.03, 0.05, 0.1, 0.2, 1 } do
					h.UIShim.advance(step)
					local now = heights()
					if now == nil then
						return
					end
					table.insert(seen, now)
				end
				local last = seen[#seen]
				for index = 1, #seen - 1 do
					local one = seen[index]
					if math.abs(one[1] - last[1]) > 0.5 or math.abs(one[2] - last[2]) > 0.5 then
						local all = {}
						for _, each in seen do
							table.insert(all, string.format("%.4g and %.4g", each[1], each[2]))
						end
						error(
							`slotsFill: the lists changed height while the window popped in: {table.concat(
								all,
								" | "
							)}`,
							0
						)
					end
				end
				check("after the pop")
			end,
		},
	},
	close = function()
		h.UI.setPetCrates(nil, 0)
		h.UI.setPets({}, {}, false)
		tidy()
	end,
}
