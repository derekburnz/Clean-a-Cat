--!nocheck
-- PetsSlotsClose (issue 4146, switch slotsClose; Derek 2026-12-23, with a picture of the Pets window on a PC: "bars
-- on right for pet slots should not have so much white space gaps invbetween"): the Pets window's slot bars (You and
-- the helpers) on a tablet or a PC.
--   PetsSlotsClose: his picture: two pets, Jo hired, Sam and Lou not yet.
--   PetsSlotsCloseMany: twelve pets, Jo and Sam hired.
-- Each fails (a script error, which the gate counts) when, on a screen that is not short, two bars stand more than
-- 16 design px apart, the first bar starts more than 12 design px under the list's top, the bars differ in height,
-- a bar runs out of the list's sides or a bar is out of sight while the list has room for it. A phone (a short
-- screen) is left as it was, and so is a window with no pet at all (the bars are all it holds). A size or switch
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
	"petRows",
	"slotsClose",
	"petEven",
}

local KINDS = { "Midas", "Ooze", "Angler", "Dragon", "King" }

local Kit = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Kit")

-- the open Pets window's slot list, or nil
local function listOf()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == "Pets" and piece:IsA("GuiObject") and piece.Visible then
			local holder = piece:FindFirstChild("Holder")
			local card = holder and holder:FindFirstChild("Card")
			local columns = card and card:FindFirstChild("Columns", true)
			local slots = columns and columns:FindFirstChild("Slots")
			local list = slots and slots:FindFirstChild("List")
			if list and list.Visible then
				return list
			end
		end
	end
	return nil
end

local function foot(piece)
	return piece.AbsolutePosition.Y + piece.AbsoluteSize.Y
end

local function open(many, hired)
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
	local pets = {}
	if many > 0 then
		table.insert(pets, { id = 1, kind = "Icicle", star = 1, slot = "player" })
	end
	if many > 1 then
		table.insert(pets, { id = 2, kind = "Ghost", star = 1, slot = "Jo" })
	end
	for id = 3, many do
		table.insert(pets, { id = id, kind = KINDS[(id % #KINDS) + 1], star = 1 })
	end
	h.UI.setPets(pets, hired, false)
	h.UI.setPetCrates("normal", 0)
	h.UI.open("Pets")
	h.UIShim.advance(1.2)
end

local function check(what)
	local list = listOf()
	if list == nil then
		return -- this size or state has no Pets window
	end
	local scale, short = Kit.screenScale()
	if short then
		return -- a phone keeps its bars as they were
	end
	local bars = {}
	for _, row in list:GetChildren() do
		if row:IsA("GuiObject") and row.Visible then
			table.insert(bars, row)
		end
	end
	table.sort(bars, function(a, b)
		return a.AbsolutePosition.Y < b.AbsolutePosition.Y
	end)
	if #bars < 3 then
		error(`slotsClose: {what}: the slot list drew {#bars} bars, the scene checks nothing`, 0)
	end
	local first = bars[1]
	local start = first.AbsolutePosition.Y - list.AbsolutePosition.Y
	if start > 12 * scale then
		error(
			string.format(
				"slotsClose: %s: the first bar starts %.0f px under the list's top",
				what,
				start
			),
			0
		)
	end
	local left, right = list.AbsolutePosition.X, list.AbsolutePosition.X + list.AbsoluteSize.X
	local held = 0
	for index, bar in bars do
		held += bar.AbsoluteSize.Y
		if math.abs(bar.AbsoluteSize.Y - first.AbsoluteSize.Y) > 0.5 then
			error(`slotsClose: {what}: the bars differ in height`, 0)
		end
		if
			bar.AbsolutePosition.X < left - 1
			or bar.AbsolutePosition.X + bar.AbsoluteSize.X > right + 1
		then
			error(
				string.format(
					"slotsClose: %s: %s runs out of the list's sides (%.0f to %.0f px, the list %.0f to %.0f px)",
					what,
					bar.Name,
					bar.AbsolutePosition.X,
					bar.AbsolutePosition.X + bar.AbsoluteSize.X,
					left,
					right
				),
				0
			)
		end
		local under = bars[index + 1]
		if under then
			local apart = under.AbsolutePosition.Y - foot(bar)
			if apart > 16 * scale or apart < 1 then
				error(
					string.format(
						"slotsClose: %s: %.0f px of white between %s and %s (bars %.0f px tall)",
						what,
						apart,
						bar.Name,
						under.Name,
						bar.AbsoluteSize.Y
					),
					0
				)
			end
		end
	end
	local last = bars[#bars]
	if foot(last) > foot(list) + 1 and held + (#bars - 1) * 16 * scale <= list.AbsoluteSize.Y then
		error(
			`slotsClose: {what}: {last.Name} is out of sight in a list with room for every bar`,
			0
		)
	end
end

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
			"PetsSlotsClose",
			function()
				open(2, { Jo = true })
				check("two pets, Jo hired")
			end,
		},
		{
			"PetsSlotsCloseMany",
			function()
				open(12, { Jo = true, Sam = true })
				check("twelve pets, Jo and Sam hired")
			end,
		},
	},
	close = function()
		local devState = game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_windowRoom")
			== true
		if not devState then
			h.flag("slotsClose", false)
			h.flag("petEven", false)
		end
		h.UI.setPetCrates(nil, 0)
		h.UI.setPets({}, {}, false)
		tidy()
	end,
}
