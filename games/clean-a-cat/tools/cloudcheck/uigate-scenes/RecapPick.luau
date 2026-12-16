--!nocheck
-- RecapPick (issue 3195, switch recapPick): the waiting cats' pill beside Next cat on a customer's recap card. Each
-- scene fails (a script error, which the gate counts) when Next cat's corner differs with the pill on and off, when
-- the pill lies over the card, the coins, the top row or any other words or button, when a face is under 44 px or
-- off the screen, or when a pill shows with nothing to pick. Issue 3202: the small phones (667 x 375, 705 x 338) draw
-- the tight look, and a scene fails when two cats wait to be picked on a common card and fewer than two faces show.
local h = ...

local NEEDS = { "customerCarry", "nextCatCarry", "queuePick", "counterLine", "recapControls" }

local function shownIn(piece, gui)
	local up = piece
	while up and up ~= gui do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		-- a ScreenGui that is off draws nothing (the leave lines keep their words while off)
		if up:IsA("ScreenGui") and not up.Enabled then
			return false
		end
		up = up.Parent
	end
	return true
end

local function find(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and shownIn(piece, gui) then
			return piece
		end
	end
	return nil
end

local function switches(pick)
	for _, name in { "recapCard", "recapCalm", "recapNextFit", "dirtLevels", "rarityMark" } do
		h.flag(name, true)
	end
	for _, name in NEEDS do
		h.flag(name, true)
	end
	h.flag("recapPick", pick)
	h.hud(true)
	-- in a full run the HudToolRow scenes leave their tool row up; no wash runs under a recap card
	h.UI.setToolRow(nil)
	h.UI.setCoins(999999)
end

-- `line` cats wait (front first), every place behind the front pickable and every cat out of its crate.
local function waiting(line)
	local QueueViewRules = h.UIShim.require("ReplicatedStorage.Shared.QueueViewRules")
	local dirt = { 2, 4, 3, 2, 1 }
	local cards = QueueViewRules.cards(line, {}, {}, nil, dirt)
	local pickable = {}
	for place = 2, #line do
		pickable[place] = true
	end
	h.UI.setRecapPickReady(function()
		return true
	end)
	h.UI.setQueue(cards, "", pickable)
end

local function recap(special)
	h.UI.showRecap({
		cat = if special then "LilacCloud" else "Cotton",
		rarity = if special then "Special" else "Common",
		coins = if special then 60 else 8,
		tip = 2,
		bonus = if special then 12 else 0,
		stars = if special then 3 else 2,
		isNew = special == true,
		full = true,
		arrived = 1,
	})
	h.UIShim.advance(1.5) -- past the pop-in
end

local function nextCorner()
	local nextCat = find("NextCat")
	if not nextCat or not nextCat:FindFirstAncestor("Card") then
		error("recapPick: no Next cat on the recap card")
	end
	return nextCat.AbsolutePosition, nextCat.AbsolutePosition + nextCat.AbsoluteSize
end

local function box(piece)
	return piece.AbsolutePosition, piece.AbsolutePosition + piece.AbsoluteSize
end

local function overlap(a0, a1, b0, b1)
	return a0.X < b1.X - 0.5 and a1.X > b0.X + 0.5 and a0.Y < b1.Y - 0.5 and a1.Y > b0.Y + 0.5
end

-- The pill with `faces` faces (`least` of them at the least): on the screen, every face a tap size, level with Next
-- cat, over nothing else.
local function checkPill(faces, least)
	local pick = find("RecapPick")
	local pill = pick and pick:FindFirstChild("Pill")
	local camera = workspace.CurrentCamera
	local view = camera.ViewportSize
	if not pick or not pill then
		-- (recapMiddle, issue 3223, on in dev's state) a phone's card is always the wide one, so the faces stand
		-- inside its foot (recapPickWide, whose own scenes check them there): enough of them is this scene's pass
		local inside = find("RecapPickIn")
		if inside then
			local count = 0
			for _, piece in inside:GetChildren() do
				if piece:IsA("GuiButton") then
					count += 1
				end
			end
			if count >= (least or 0) then
				return
			end
		end
		-- no room beside the card for even one tight face (79 design px and what is kept clear): no pill there
		if (least or 0) > 0 then
			error("recapPick: no pill beside the recap card")
		end
		local card = find("Card")
		local layer = card and card:FindFirstAncestor("Recap")
		local scale = math.clamp(math.min(view.X / 1280, view.Y / 720), 0.75, 1.3)
		local room = layer.AbsolutePosition.X
			+ layer.AbsoluteSize.X
			- (card.AbsolutePosition.X + card.AbsoluteSize.X)
		if room / scale >= 92 then
			error(
				string.format("recapPick: no pill beside the recap card with %.0f px of room", room)
			)
		end
		return
	end
	local p0, p1 = box(pick)
	if p0.X < 0 or p0.Y < 0 or p1.X > view.X + 0.5 or p1.Y > view.Y + 0.5 then
		error(
			string.format(
				"recapPick: the pill runs off the screen (%.0f, %.0f to %.0f, %.0f)",
				p0.X,
				p0.Y,
				p1.X,
				p1.Y
			)
		)
	end
	local count = 0
	for _, face in pill:GetChildren() do
		if face:IsA("GuiButton") then
			count += 1
			if face.AbsoluteSize.X < 44 or face.AbsoluteSize.Y < 44 then
				error(
					string.format(
						"recapPick: %s is %.1f px, under the 44 px tap size",
						face.Name,
						face.AbsoluteSize.X
					)
				)
			end
			if not face:FindFirstChild("Face", true) or not face:FindFirstChild("Gem") then
				error("recapPick: a face without its portrait ring or gem")
			end
		end
	end
	-- as many as wait, or fewer where the room beside the card is short (RecapPickRules.layout), never none
	if count < math.max(1, least or 0) or count > faces then
		error(
			string.format(
				"recapPick: %d faces, expected %d to %d",
				count,
				math.max(1, least or 0),
				faces
			)
		)
	end
	local _, next1 = nextCorner()
	local _, pill1 = box(pill)
	if math.abs(pill1.Y - next1.Y) > 4 then
		error(
			string.format(
				"recapPick: the pill's bottom %.1f is not level with Next cat's %.1f",
				pill1.Y,
				next1.Y
			)
		)
	end
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		local words = (piece:IsA("TextLabel") or piece:IsA("TextButton")) and piece.Text ~= ""
		local pressable = piece:IsA("GuiButton")
		local card = piece.Name == "Card" and piece:IsA("GuiObject")
		if
			(words or pressable or card)
			and not piece:IsDescendantOf(pick)
			and shownIn(piece, gui)
			and piece.AbsoluteSize.X > 0
			and piece.AbsoluteSize.X < view.X * 0.9
		then
			local b0, b1 = box(piece)
			if overlap(p0, p1, b0, b1) then
				error(
					string.format(
						"recapPick: the pill lies over %s (%.0f, %.0f to %.0f, %.0f)",
						piece:GetFullName(),
						b0.X,
						b0.Y,
						b1.X,
						b1.Y
					)
				)
			end
		end
	end
end

-- Next cat's corners with the pill off, then on: they must not move by a pixel.
local function steadyWith(line, faces, least, special)
	-- in dev's switch state (--devstate) the gate pins every dev switch on, recapPick too: there the pill cannot be
	-- turned off to compare, so only the pill itself is checked
	local pinned = game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_recapPick")
	switches(pinned == true)
	waiting(line)
	recap(special)
	if pinned then
		checkPill(faces, least)
		return
	end
	if find("RecapPick") then
		error("recapPick: the pill shows with the switch off")
	end
	local off0, off1 = nextCorner()
	h.flag("recapPick", true)
	h.UIShim.advance(1)
	local on0, on1 = nextCorner()
	if (off0 - on0).Magnitude > 0.01 or (off1 - on1).Magnitude > 0.01 then
		error(
			string.format(
				"recapPick: Next cat moved with the pill on, from %.2f, %.2f to %.2f, %.2f",
				off0.X,
				off0.Y,
				on0.X,
				on0.Y
			)
		)
	end
	checkPill(faces, least)
end

return {
	scenes = {
		{
			"RecapPickThree",
			function()
				-- five wait: the front cat is Next cat's, three faces show (a level 4 cat first), the fifth is left out
				-- (issue 3202) two or more of them on every screen, the smallest phones too
				steadyWith({ "Muffin", "Toffee", "Patches", "LilacCloud", "Cotton" }, 3, 2)
			end,
		},
		{
			"RecapPickOne",
			function()
				steadyWith({ "Muffin", "Toffee" }, 1, 1)
			end,
		},
		{
			"RecapPickSpecial",
			function()
				-- (issue 3202) the widest card (a new Special cat with its bonus row): as many faces as the room
				-- holds, none where it holds none, and never one cut by the screen or over the card
				steadyWith({ "Muffin", "Toffee", "Patches", "LilacCloud" }, 3, nil, true)
			end,
		},
		{
			"RecapPickNone",
			function()
				-- one cat waits: Next cat takes it, so no pill and no gap
				switches(true)
				waiting({ "Muffin" })
				recap()
				if find("RecapPick") then
					error("recapPick: a pill shows with one cat waiting")
				end
				-- a cat still in its crate gets no face
				h.UI.closeAll()
				local QueueViewRules = h.UIShim.require("ReplicatedStorage.Shared.QueueViewRules")
				local cards = QueueViewRules.cards({ "Muffin", "Toffee" }, {}, {})
				h.UI.setRecapPickReady(function()
					return false
				end)
				h.UI.setQueue(cards, "", { [2] = true })
				recap()
				if find("RecapPick") then
					error("recapPick: a pill shows for a cat still in its crate")
				end
			end,
		},
		-- last: the side card on a phone stays on into nothing after it
		{
			"RecapPickSide",
			function()
				local Recap = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Recap")
				Recap.sideOnPhones = true
				h.flag("recapSide", true)
				steadyWith({ "Muffin", "Toffee", "Patches", "LilacCloud" }, 3)
			end,
		},
	},
	close = function()
		h.UI.setRecapPickReady(nil)
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Recap").sideOnPhones = false
	end,
}
