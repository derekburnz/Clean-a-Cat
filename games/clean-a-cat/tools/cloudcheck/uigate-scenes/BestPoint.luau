--!nocheck
-- BestPoint (issue 4168, switch bestPoint; Derek 2026-12-23: "also add a context tutorial after they finish up with
-- opening crates to just point at equip best next time they open pet menu"): the first-time yellow arrow beside the
-- Pets window's Equip Best button. Each scene fails (a script error, which the gate counts) on a miss.
--   BestPoint        three pets, none on, no crate held, Equip Best never pressed: the arrow points at Equip Best,
--                    shows, and lies on no other button and no words of the window
--   BestPointQuiet   no arrow while a crate is still to open, with the mark in the save, before the save is known,
--                    with the best pets already on, under another caller's arrow (which is left alone) and with the
--                    switch off
--   BestPointGone    the press on Equip Best ends the arrow and it stays gone on the next open
-- A size or switch state whose Pets window shows no Equip Best button is left out.
local h = ...

-- (arrowGate, issue 4607) an arrow is shown with its two answers; here the task is always there to do
local TO_DO = {
	can = function()
		return true
	end,
	done = function()
		return false
	end,
}

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local GuideArrow = h.UIShim.require(CLIENT .. "UI.GuideArrow")
local Point = h.UIShim.require(CLIENT .. "Controllers.EquipPointController")
local EquipBestRules = h.UIShim.require("ReplicatedStorage.Shared.EquipBestRules")
local LiveFlags = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags")
local Players = game:GetService("Players")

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
	"arrowClear",
}

-- the open slots with Jo hired, best first (CrateViewRules.slotRows)
local SLOTS = { "player", "Jo1" }
local OFF = {
	{ id = 1, kind = "Icicle", star = 1 },
	{ id = 2, kind = "Ooze", star = 1 },
	{ id = 3, kind = "Midas", star = 1 },
}

local function open(pets, crates, seen)
	local devState = game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_windowRoom")
		== true
	h.hud(true)
	if not devState then
		for _, name in CHAIN do
			h.flag(name, true)
		end
	end
	h.flag("bestPoint", true)
	GuideArrow.point(nil)
	Point.wire()
	Players.LocalPlayer:SetAttribute("BubblesSeen", seen)
	Point.forget()
	h.UI.closeAll()
	h.UIShim.advance(1.5)
	h.UIShim.require(CLIENT .. "UI.Window").forget()
	h.UI.setPets(pets, { Jo = true }, false)
	h.UI.setPetCrates(if crates > 0 then "normal" else nil, crates)
	h.UI.open("Pets")
	h.UIShim.advance(1.2)
	Point.check()
	h.UIShim.advance(0.6) -- the arrow reads the screen and takes its place
end

-- the open Pets window's Equip Best button, or nil where this size or state shows none
local function button()
	local window = h.UI.windowFrame("Pets")
	if window == nil or not window.Visible then
		return nil
	end
	for _, piece in window:GetDescendants() do
		if piece.Name == "EquipBest" and piece:IsA("GuiButton") and piece.Visible then
			return piece
		end
	end
	return nil
end

local function arrow()
	local layer = Players.LocalPlayer.PlayerGui:FindFirstChild("CleanACat_GuideArrow")
	local holder = layer and layer:FindFirstChild("Arrow")
	if layer and layer.Enabled and holder and holder.Visible then
		return holder
	end
	return nil
end

local function shown(piece, root)
	local up = piece
	while up and up ~= root do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		up = up.Parent
	end
	return true
end

local function none(what)
	if button() == nil then
		return
	end
	if GuideArrow.pointed() ~= nil or arrow() ~= nil then
		error(`bestPoint: {what}: the arrow shows`, 0)
	end
end

return {
	scenes = {
		{
			"BestPoint",
			function()
				open(OFF, 0, "")
				local best = button()
				if best == nil then
					return
				end
				if GuideArrow.pointed() ~= best then
					error(
						"bestPoint: three pets off, no crate, never pressed: no arrow on Equip Best",
						0
					)
				end
				local holder = arrow()
				if holder == nil then
					error("bestPoint: the arrow found no clear place beside Equip Best", 0)
				end
				-- in the same space: the arrow's layer ignores Roblox's top inset, the window's may not
				local layer = holder:FindFirstAncestorWhichIsA("ScreenGui")
				local full = layer:FindFirstChild("Full")
				local lift = if full then full.AbsolutePosition else Vector2.zero
				local a1 = holder.AbsolutePosition
				local a2 = a1 + holder.AbsoluteSize
				local view = workspace.CurrentCamera.ViewportSize
				if a1.X < -0.5 or a1.Y < -0.5 or a2.X > view.X + 0.5 or a2.Y > view.Y + 0.5 then
					error("bestPoint: the arrow runs off the screen", 0)
				end
				local window = h.UI.windowFrame("Pets")
				for _, piece in window:GetDescendants() do
					local words = piece:IsA("TextLabel") and piece.Text ~= ""
					if
						(words or piece:IsA("GuiButton"))
						and piece ~= best
						and not piece:IsDescendantOf(best)
						and not best:IsDescendantOf(piece)
						and shown(piece, window)
					then
						local size = piece.AbsoluteSize
						local big = size.X > view.X * 0.4 and size.Y > view.Y * 0.4
						local p1 = piece.AbsolutePosition
						local p2 = p1 + size
						if
							size.X > 0
							and size.Y > 0
							and not big
							and math.min(a2.X, p2.X) - math.max(a1.X, p1.X) > 1
							and math.min(a2.Y, p2.Y) - math.max(a1.Y, p1.Y) > 1
						then
							error(
								string.format(
									"bestPoint: the arrow lies on %s (%s) (lift %.0f)",
									piece.Name,
									if piece:IsA("TextLabel") then piece.Text else piece.ClassName,
									lift.Y
								),
								0
							)
						end
					end
				end
			end,
		},
		{
			"BestPointQuiet",
			function()
				open(OFF, 1, "")
				none("a crate still to open")
				open(OFF, 0, "moreTray,equipBest")
				none("the mark in the save")
				open(OFF, 0, nil)
				none("the save not known yet")
				-- the same pets with Equip Best's own moves done
				local on = {}
				for _, pet in OFF do
					table.insert(on, table.clone(pet))
				end
				for _, move in EquipBestRules.plan(on, SLOTS) do
					for _, pet in on do
						if pet.id == move.id then
							pet.slot = move.slot
						end
					end
				end
				if #EquipBestRules.plan(on, SLOTS) ~= 0 then
					error("bestPoint: the scene's pets are not on their best slots", 0)
				end
				open(on, 0, "")
				none("the best pets already on")
				-- another caller's arrow is never taken or cleared
				open(OFF, 0, "")
				local best = button()
				if best then
					local other = h.UI.windowFrame("Pets"):FindFirstChild("Close", true)
						or best.Parent
					GuideArrow.point(other, nil, TO_DO)
					Point.check()
					if GuideArrow.pointed() ~= other then
						error("bestPoint: it took or cleared another caller's arrow", 0)
					end
					GuideArrow.point(nil)
				end
				open(OFF, 0, "")
				h.flag("bestPoint", false)
				Point.check()
				-- dev's switch state pins every switch on: only a plain size can turn it off
				if not LiveFlags.isOn("bestPoint") then
					none("the switch off")
				end
			end,
		},
		{
			"BestPointGone",
			function()
				open(OFF, 0, "")
				local best = button()
				if best == nil then
					return
				end
				if GuideArrow.pointed() ~= best then
					error("bestPoint: no arrow before the press", 0)
				end
				h.UIShim.fire(h.UIShim.eventOf(best, "Activated"))
				h.UIShim.advance(0.3)
				none("after the press on Equip Best")
				h.UI.closeAll()
				h.UIShim.advance(1.5)
				h.UI.open("Pets")
				h.UIShim.advance(1.2)
				Point.check()
				none("on the next open after the press")
			end,
		},
	},
	close = function()
		GuideArrow.point(nil)
		Players.LocalPlayer:SetAttribute("BubblesSeen", nil)
		Point.forget()
		h.UI.setPetCrates(nil, 0)
		h.UI.setPets({}, {}, false)
		h.UIShim.require(CLIENT .. "UI.Window").forget()
	end,
}
