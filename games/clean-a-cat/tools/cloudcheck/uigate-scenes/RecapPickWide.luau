--!nocheck
-- RecapPickWide (issue 3212, switch recapPickWide): the waiting cats' faces on the wide recap card (more than four
-- coin rows, two to a line: every recap of a new save). Round 6 of the Studio timing run saw no face on it on an
-- iPhone 14 or a Galaxy A06: the card fills the width, so no pill fits beside it. Each scene fails (a script error,
-- which the gate counts) when fewer than two faces show with two or more cats to pick, when a face is under 44 px,
-- off the screen, outside the card's foot or over the total, Next cat or a coin row, when Next cat's corners differ
-- with the switch on and off, or when a tap on a face does not close the card with that cat as the pick.
local h = ...

-- the last two as on dev: without them a row's words run off a phone's card at Roblox's largest text
local NEEDS = {
	"customerCarry",
	"nextCatCarry",
	"queuePick",
	"counterLine",
	"recapControls",
	"recapMiddle",
	"recapTidy",
}

local function shownIn(piece, gui)
	local up = piece
	while up and up ~= gui do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		if up:IsA("ScreenGui") and not up.Enabled then
			return false
		end
		up = up.Parent
	end
	return true
end

local function playerGui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local function find(name)
	local gui = playerGui()
	for _, piece in gui:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and shownIn(piece, gui) then
			return piece
		end
	end
	return nil
end

local function pinned()
	return game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_recapPickWide") == true
end

local function switches(wide)
	for _, name in
		{ "recapCard", "recapCalm", "recapNextFit", "dirtLevels", "rarityMark", "recapPick" }
	do
		h.flag(name, true)
	end
	for _, name in NEEDS do
		h.flag(name, true)
	end
	h.flag("recapPickWide", wide)
	h.hud(true)
	h.UI.setToolRow(nil)
	h.UI.setCoins(999999)
end

-- `line` cats wait (front first), every place behind the front pickable and every cat out of its crate.
local function waiting(line)
	local QueueViewRules = h.UIShim.require("ReplicatedStorage.Shared.QueueViewRules")
	local cards = QueueViewRules.cards(line, {}, {}, nil, { 2, 4, 3, 2, 1 })
	local pickable = {}
	for place = 2, #line do
		pickable[place] = true
	end
	h.UI.setRecapPickReady(function()
		return true
	end)
	h.UI.setQueue(cards, "", pickable)
end

-- A new save's recap: six coin rows, so the card is the wide one. `big` is a long total.
local function recap(onClose, big)
	h.UI.showRecap({
		cat = "Cotton",
		rarity = "Common",
		coins = if big then 123456 else 8,
		grade = 3,
		speed = 6,
		early = 4,
		dirt = 5,
		bow = 4,
		bowTier = "Ribbon",
		tip = 6,
		bonus = 0,
		stars = 5,
		score = 5,
		isNew = true,
		full = true,
		arrived = 1,
	}, onClose)
	h.UIShim.advance(1.5) -- past the pop-in
end

local function box(piece)
	return piece.AbsolutePosition, piece.AbsolutePosition + piece.AbsoluteSize
end

local function overlap(a0, a1, b0, b1)
	return a0.X < b1.X - 0.5 and a1.X > b0.X + 0.5 and a0.Y < b1.Y - 0.5 and a1.Y > b0.Y + 0.5
end

local function nextCorner()
	local nextCat = find("NextCat")
	if not nextCat or not nextCat:FindFirstAncestor("Card") then
		error("recapPickWide: no Next cat on the recap card")
	end
	return box(nextCat)
end

-- Every face showing now, in the card or in the pill beside it.
local function faces()
	local out = {}
	for _, holder in { find("RecapPickIn"), find("RecapPick") } do
		for _, piece in holder:GetDescendants() do
			if piece:IsA("GuiButton") and string.sub(piece.Name, 1, 8) == "PickFace" then
				table.insert(out, piece)
			end
		end
	end
	table.sort(out, function(a, b)
		return a.Name < b.Name
	end)
	return out
end

-- At least `least` faces, each a tap size and on the screen; the ones in the card inside its foot, over nothing.
local function checkFaces(least)
	local view = workspace.CurrentCamera.ViewportSize
	local found = faces()
	if #found < least then
		error(
			string.format(
				"recapPickWide: %d faces on the wide card, expected %d or more",
				#found,
				least
			)
		)
	end
	local inCard = find("RecapPickIn")
	if inCard and find("RecapPick") then
		error("recapPickWide: faces both in the card and in the pill beside it")
	end
	local card = find("Card")
	local c0, c1 = box(card)
	local gui = playerGui()
	for _, face in found do
		local f0, f1 = box(face)
		if face.AbsoluteSize.X < 44 or face.AbsoluteSize.Y < 44 then
			error(
				string.format(
					"recapPickWide: %s is %.1f px, under the 44 px tap size",
					face.Name,
					face.AbsoluteSize.X
				)
			)
		end
		if f0.X < 0 or f0.Y < 0 or f1.X > view.X + 0.5 or f1.Y > view.Y + 0.5 then
			error(string.format("recapPickWide: %s runs off the screen", face.Name))
		end
		if not face:FindFirstChild("Face", true) or not face:FindFirstChild("Gem") then
			error("recapPickWide: a face without its portrait ring or gem")
		end
		if inCard then
			if f0.X < c0.X or f0.Y < c0.Y or f1.X > c1.X or f1.Y > c1.Y then
				error(
					string.format(
						"recapPickWide: %s is in the card's foot but pokes out of the card",
						face.Name
					)
				)
			end
			for _, piece in card:GetDescendants() do
				local words = (piece:IsA("TextLabel") or piece:IsA("TextButton"))
					and piece.Text ~= ""
				local pressable = piece:IsA("GuiButton")
				local plate = piece.Name == "Total"
				if
					(words or pressable or plate)
					and piece ~= face
					and not piece:IsDescendantOf(face)
					and piece:IsA("GuiObject")
					and shownIn(piece, gui)
					and piece.AbsoluteSize.X > 0
				then
					local b0, b1 = box(piece)
					if overlap(f0, f1, b0, b1) then
						error(
							string.format(
								"recapPickWide: %s lies over %s",
								face.Name,
								piece:GetFullName()
							)
						)
					end
				end
			end
		end
	end
	return found
end

-- The total stays wholly inside the card's right column (the faces only move it left).
local function checkTotal()
	local total = find("Total")
	local foot = find("Foot")
	if not total or not foot then
		error("recapPickWide: no total on the card")
	end
	if total.AbsolutePosition.X < foot.AbsolutePosition.X - 0.5 then
		error(
			string.format(
				"recapPickWide: the total starts at %.1f, left of the foot's %.1f",
				total.AbsolutePosition.X,
				foot.AbsolutePosition.X
			)
		)
	end
end

-- Next cat's corners with the switch off, then on: they must not move by a pixel. In dev's switch state the gate pins
-- the switch on, so there only the faces are checked.
local function steadyWith(line, least, big)
	local pin = pinned()
	switches(pin)
	waiting(line)
	recap(nil, big)
	if not pin then
		if find("RecapPickIn") then
			error("recapPickWide: faces in the card with the switch off")
		end
		local off0, off1 = nextCorner()
		h.flag("recapPickWide", true)
		h.UIShim.advance(1)
		local on0, on1 = nextCorner()
		if (off0 - on0).Magnitude > 0.01 or (off1 - on1).Magnitude > 0.01 then
			error(
				string.format(
					"recapPickWide: Next cat moved with the faces on, from %.2f, %.2f to %.2f, %.2f",
					off0.X,
					off0.Y,
					on0.X,
					on0.Y
				)
			)
		end
	end
	checkTotal()
	return checkFaces(least)
end

return {
	scenes = {
		{
			"RecapPickWideThree",
			function()
				-- five wait: the front cat is Next cat's; two or more of the next three show on every screen
				steadyWith({ "Muffin", "Toffee", "Patches", "LilacCloud", "Cotton" }, 2)
			end,
		},
		{
			"RecapPickWideOne",
			function()
				steadyWith({ "Muffin", "Toffee" }, 1)
			end,
		},
		{
			"RecapPickWideBigTotal",
			function()
				-- a six digit total takes the room of a face or two: never a face over it, and it never leaves the foot
				steadyWith({ "Muffin", "Toffee", "Patches", "LilacCloud" }, 1, true)
			end,
		},
		{
			"RecapPickWideTap",
			function()
				-- a tap on the second face closes the card with that cat as the pick, as in the pill
				switches(true)
				waiting({ "Muffin", "Toffee", "Patches", "LilacCloud" })
				local how, picked
				recap(function(closedHow, pick)
					how, picked = closedHow, pick
				end)
				local found = checkFaces(2)
				h.UIShim.fire(h.UIShim.eventOf(found[2], "Activated"))
				h.UIShim.advance(0.5)
				if how ~= "pick" or not picked or picked.place ~= 3 or picked.cat ~= "Patches" then
					error(
						string.format(
							"recapPickWide: the tap on face 2 closed as %s with %s at %s",
							tostring(how),
							tostring(picked and picked.cat),
							tostring(picked and picked.place)
						)
					)
				end
				if find("PickFace1") then
					error("recapPickWide: a face still shows after the card closed")
				end
				-- shown again for the picture
				recap()
			end,
		},
		{
			"RecapPickWideNone",
			function()
				-- one cat waits: Next cat takes it, so no face and the total where it was
				switches(true)
				waiting({ "Muffin" })
				recap()
				if find("RecapPickIn") or find("RecapPick") then
					error("recapPickWide: a face shows with one cat waiting")
				end
			end,
		},
	},
	close = function()
		h.UI.setRecapPickReady(nil)
	end,
}
