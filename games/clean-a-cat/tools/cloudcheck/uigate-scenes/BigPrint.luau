--!nocheck
-- BigPrint (issue 3229, switch bigPrint): the photo's large print on the screen (Effects/BigPrint), at every size
-- the gate runs. The first scene frames a cat in the tub as Spa/WashView does, stands the photo camera where
-- PhotoSpotRules.place puts it (as the WashHints scenes do), pops the print out of the camera's top and stops it at
-- rest. It fails when the picture is under 15% of the screen's height or 56 px, when the photo leaves the screen,
-- sits under the top bar or over the touch controls' zones, or covers the middle of the cat. The second opens the
-- recap card and flies the print: it fails when the print does not land on the card's portrait. The third (switch
-- printBack, issue 3901) is the first with the print popped from the middle of the camera's back. The last (switch
-- printGone, issue 3500) opens the recap card and steps the print to the card's moment: it fails when any of the
-- print still draws over the recap.
-- BigPrintMoves (switch photoMove, issue 5192) steps the print at 30 frames a second: it fails when the photo stands
-- still for a frame while it is up.
-- The layer is PhotoFx's own (CleanACat_Fx_PhotoFlash); the world is a model of the game's, as in WashHints.
local h = ...

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")

local BigPrint = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.Effects.BigPrint")
local WashScreenRules = h.UIShim.require("ReplicatedStorage.Shared.WashScreenRules")
local PhotoSpotRules = h.UIShim.require("ReplicatedStorage.Shared.PhotoSpotRules")

local FOV = 50 -- Effects/WashCamera's SCENE.fov
local SEAT = Vector3.new(0, 1.5, 0) -- the tub's floor; the tub at the origin, front -Z
local PHOTO_SPOT = CFrame.new(-4.5, 0, -1) -- ScrubController PHOTO_SPOT
local PHOTO_HIT = Vector3.new(2.2, 3.4, 2.2) -- ScrubController PHOTO_HIT_SIZE
local CAMERA_TOP = 2.44 + 0.88 / 2 -- studs over the camera's foot: its body's top (CleanACat_Prop_PhotoCamera)
local CAMERA_BACK = Vector3.new(0, 2.44, 0) -- its body's middle; the back face is 0.35 further from the tub
local CAT = Vector3.new(2.1, 3.0, 2.3) -- a usual cat's box in the tub
local OUT = 0.84 -- the print's ticks with washFinal
local LAYER = "CleanACat_Fx_PhotoFlash"

local shown = nil

local function layer()
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local old = playerGui:FindFirstChild(LAYER)
	if old then
		old:Destroy()
	end
	local g = Instance.new("ScreenGui")
	g.Name = LAYER
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.ScreenInsets = Enum.ScreenInsets.None
	g.DisplayOrder = 40
	g.Parent = playerGui
	return g
end

-- The wash camera on a usual cat; returns the cat's middle on the screen and the photo camera's top there (`back`: the
-- middle of its back, the side away from the tub).
local function frame(back)
	h.UIShim.setProjecting(true)
	local middle = SEAT + Vector3.new(0, CAT.Y / 2, 0)
	local distance = WashScreenRules.frontDistance(CAT.Y, FOV)
	local look = middle + Vector3.new(0, WashScreenRules.frontLookUp(distance, FOV), 0)
	local from =
		WashScreenRules.frontFrom(look, Vector3.new(0, 0, -1), distance, middle.Y + CAT.Y * 0.3)
	local cam = workspace.CurrentCamera
	cam.FieldOfView = FOV
	cam.CFrame = CFrame.lookAt(from, look)
	local foot = PhotoSpotRules.place(
		CFrame.new(),
		PHOTO_SPOT.Position,
		PHOTO_HIT,
		cam.CFrame,
		FOV,
		cam.ViewportSize,
		GuiService:GetGuiInset().Y,
		CFrame.new(middle),
		CAT
	)
	local leaves = foot + Vector3.new(0, CAMERA_TOP, 0)
	if back then
		leaves = foot + CAMERA_BACK + Vector3.new(foot.X, 0, foot.Z).Unit * 0.35
	end
	local top = cam:WorldToViewportPoint(leaves)
	local cat = cam:WorldToViewportPoint(middle)
	return Vector2.new(cat.X, cat.Y), Vector2.new(top.X, top.Y)
end

-- The photo's box in viewport pixels (the layer ignores the top bar's inset)
local function box(photo, root)
	local at = photo.AbsolutePosition - root.AbsolutePosition
	return at.X, at.Y, at.X + photo.AbsoluteSize.X, at.Y + photo.AbsoluteSize.Y
end

-- The photo popped and at rest on the screen, out of the camera's top or (`back`) its back
local function atRest(back)
	h.hud(true)
	local cat, top = frame(back)
	local view = workspace.CurrentCamera.ViewportSize
	local g = layer()
	shown = BigPrint.show(g, top, false)
	shown.step(0.5, OUT) -- popped, developed, at rest
	local root = g:FindFirstChild("BigPrint")
	local photo = root and root:FindFirstChild("Photo")
	local picture = photo and photo:FindFirstChild("Picture")
	if not picture or not picture:FindFirstChild("Portrait") then
		error("bigPrint: no photo with a portrait on the screen")
	end
	local side = picture.AbsoluteSize.Y
	if side < 56 or side < view.Y * 0.15 then
		error(
			string.format("bigPrint: the picture is %.0f px on a %.0f px high screen", side, view.Y)
		)
	end
	local x1, y1, x2, y2 = box(photo, root)
	local inset = GuiService:GetGuiInset().Y
	if x1 < 200 or x2 > view.X - 200 or y1 < inset or y2 > view.Y then
		error(
			string.format(
				"bigPrint: the photo at (%.0f, %.0f)-(%.0f, %.0f) leaves the screen's clear middle (%.0f x %.0f)",
				x1,
				y1,
				x2,
				y2,
				view.X,
				view.Y
			)
		)
	end
	if cat.X > x1 and cat.X < x2 and cat.Y > y1 and cat.Y < y2 then
		error("bigPrint: the photo covers the middle of the cat")
	end
end

return {
	scenes = {
		{
			"BigPrintAtRest",
			function()
				atRest(false)
			end,
		},
		{
			"BigPrintFromBack",
			function()
				atRest(true)
			end,
		},
		{
			"BigPrintFlies",
			function()
				local _, top = frame()
				h.recap(true)
				h.UIShim.advance(1.5) -- the card's pop-in
				local g = layer()
				shown = BigPrint.show(g, top, false)
				shown.step(0.5, OUT)
				shown.step(OUT + BigPrint.FLY * 0.999, OUT) -- landed, not yet destroyed
				local root = g:FindFirstChild("BigPrint")
				local photo = root:FindFirstChild("Photo")
				local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
				local recap = playerGui:FindFirstChild("Recap", true)
				local holder = recap and recap:FindFirstChild("CardHolder")
				local tile = holder and holder:FindFirstChild("TileBox", true)
				if not tile or tile.AbsoluteSize.X < 1 then
					error("bigPrint: the recap card's portrait was not found")
				end
				local landed = photo.AbsolutePosition + photo.AbsoluteSize / 2
				local want = tile.AbsolutePosition + tile.AbsoluteSize / 2
				if (landed - want).Magnitude > 6 then
					error(
						string.format(
							"bigPrint: the photo lands at (%.0f, %.0f), the card's portrait is at (%.0f, %.0f)",
							landed.X,
							landed.Y,
							want.X,
							want.Y
						)
					)
				end
				shown.step(OUT + BigPrint.FLY * 0.3, OUT) -- the picture the gate keeps: mid flight
			end,
		},
		{
			"BigPrintMoves",
			function()
				local _, top = frame(true)
				local g = layer()
				shown = BigPrint.show(g, top, false, true, true)
				local photo = g:FindFirstChild("BigPrint"):FindFirstChild("Photo")
				local grow = photo:FindFirstChildOfClass("UIScale")
				local out = 0.95 -- PhotoBeatRules.MOVE_SECONDS
				local size, tilt = -1, -1
				for i = 0, math.floor((out - BigPrint.GONE_BY) * 30) do
					shown.step(i / 30, out)
					if photo.Rotation == tilt or grow.Scale == size then
						error(string.format("photoMove: the photo stands still at %.2f s", i / 30))
					end
					size, tilt = grow.Scale, photo.Rotation
				end
				shown.step(out * 0.6, out) -- the picture the gate keeps
			end,
		},
		{
			"BigPrintGoneBeforeRecap",
			function()
				local _, top = frame()
				local g = layer()
				shown = BigPrint.show(g, top, false, true)
				shown.step(0.5, OUT)
				local root = g:FindFirstChild("BigPrint")
				local photo = root:FindFirstChild("Photo")
				if photo.GroupTransparency > 0 then
					error("printGone: the photo is not solid before it leaves")
				end
				shown.step(OUT - BigPrint.GONE_BY, OUT) -- the print's end, less a frame or two
				if root.Visible and photo.GroupTransparency < 1 then
					error(
						string.format(
							"printGone: the photo still shows (%.2f) as the recap card draws",
							1 - photo.GroupTransparency
						)
					)
				end
				-- a recap that shows sooner: the print hides at once
				local early = BigPrint.show(g, top, false, true)
				early.step(0.5, OUT)
				h.recap(true)
				h.UIShim.advance(1.5)
				early.step(0.5 + BigPrint.LOOK + 0.01, OUT)
				local roots = 0
				for _, child in g:GetChildren() do
					if child.Name == "BigPrint" and child.Visible then
						local p = child:FindFirstChild("Photo")
						if p and p.GroupTransparency < 1 then
							roots += 1
						end
					end
				end
				early.destroy()
				if roots > 0 then
					error(
						"printGone: the photo draws over a recap that showed before the print's end"
					)
				end
			end,
		},
	},
	close = function()
		h.UIShim.setProjecting(false)
		if shown then
			shown.destroy()
			shown = nil
		end
		local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local old = playerGui and playerGui:FindFirstChild(LAYER)
		if old then
			old:Destroy()
		end
	end,
}
