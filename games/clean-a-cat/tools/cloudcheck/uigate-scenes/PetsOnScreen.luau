--!nocheck
-- PetsOnScreen (issue 3351, switch roomEdge; Derek 2026-12-16: "the pets menu seems to open up off screen after a
-- certain amount of pets"): the Pets window opened fresh with 4 and 30 pets. Fails (a script error, which the gate
-- counts) when its X leaves the room under the top bar or the screen's right edge, or, with roomEdge on at a big
-- screen's scale (over 1), when the card or its X keeps less than 3% of the room's height clear above or below.
-- Outside dev's switch state the window switches the frame needs are turned on here, so the bigger gated sizes
-- (console at scale 1.3, the iPad Pro) check the big screen rule too.
local h = ...

local CHAIN = {
	"hudQuick",
	"windowFit",
	"windowCentre",
	"tabRowStill",
	"tabRowWide",
	"tabRowCalm",
	"tabRowFirst",
	"tabFrame",
	"tabFrameFirst",
	"windowBig",
	"windowRoom",
	"menuEdgeFit",
	"pets",
	"petsWindow",
	"petsTidy",
	"equipBest",
	"crateMenu",
	"roomEdge",
}

local KINDS = { "Midas", "Ooze", "Clover", "Angler", "Dragon" }

local function cardOf(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and piece.Visible then
			local holder = piece:FindFirstChild("Holder")
			local card = holder and holder:FindFirstChild("Card")
			if card then
				return card, piece
			end
		end
	end
	return nil
end

local function scene(n)
	return function()
		local pins = game:GetService("ReplicatedStorage")
		local devState = pins:GetAttribute("UIGatePin_roomEdge") == true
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
		for i = 1, n do
			table.insert(pets, { id = i, kind = KINDS[(i % #KINDS) + 1], star = 1 })
		end
		h.UI.setPets(pets, {}, false)
		h.UI.setPetCrates("normal", 2)
		h.UI.open("Pets")
		h.UIShim.advance(1.2)
		local card, layer = cardOf("Pets")
		if card == nil then
			return -- this size or state has no Pets window
		end
		local x = card:FindFirstChild("Close", true)
		local roomTop = layer.AbsolutePosition.Y
		local roomH = layer.AbsoluteSize.Y
		local roomBottom = roomTop + roomH
		local top = card.AbsolutePosition.Y
		local bottom = top + card.AbsoluteSize.Y
		if x and x.Visible then
			top = math.min(top, x.AbsolutePosition.Y)
			local right = x.AbsolutePosition.X + x.AbsoluteSize.X
			local screenW = workspace.CurrentCamera.ViewportSize.X
			if x.AbsolutePosition.Y < roomTop - 0.5 or right > screenW + 0.5 then
				error(
					string.format(
						"roomEdge: %d pets, the X at %.0f, %.0f to %.0f leaves the room (top %.0f, width %.0f)",
						n,
						x.AbsolutePosition.Y,
						x.AbsolutePosition.X,
						right,
						roomTop,
						screenW
					)
				)
			end
		end
		local Kit = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Kit")
		if pins:GetAttribute("LiveFlag_roomEdge") and Kit.screenScale() > 1 then
			local least = 0.03 * roomH
			if top - roomTop < least or roomBottom - bottom < least then
				error(
					string.format(
						"roomEdge: %d pets, %.0f px clear above and %.0f below in a %.0f px room (at least %.0f)",
						n,
						top - roomTop,
						roomBottom - bottom,
						roomH,
						least
					)
				)
			end
		end
	end
end

return {
	scenes = {
		{ "PetsOnScreenFew", scene(4) },
		{ "PetsOnScreenMany", scene(30) },
	},
}
