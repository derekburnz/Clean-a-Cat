--!nocheck
-- WashHints (issue 2385, Derek 2026-12-08: "some of the motion tutorials still do not show on cat properly"): the wash
-- show-how finger (UI/HUD/ShowHow) over every wash step, in the wash camera, at every size the gate runs. Each scene
-- turns on the gate's pinhole camera (UIShim.setProjecting), frames a cat in the tub the way Spa/WashView does
-- (WashScreenRules.frontDistance, .frontLookUp, .frontFrom), gives the hint the sources ScrubController gives it
-- (hintSpot, nextClaw, nextBow) and plays the motion for two of its loops. It fails when the fingertip leaves the
-- cat's box on the screen (the scrub, lather, rinse and brush) or the screen's safe area (every step), or never
-- shows. Three cats (small, usual, big), the cat turned a quarter (washSides keeps the camera while he turns), and
-- for the scrub and the rinse the mark left in the worst places (low on a leg, on his side, under the water line).
--
-- The world here is a model of the game's, not the game: the cats' boxes are typical sizes, the bow stands where
-- BowTableRules.front puts it on the screen, the photo camera where PhotoSpotRules.place stands it from
-- ScrubController's PHOTO_SPOT (switch photoInView, issue 2412). Studio stays the judge of the real models; this keeps
-- the maths that put the finger on them from drifting. The photo scene also fails when the camera's tap box is not
-- wholly on the screen (PhotoSpotRules.fits) or stands in front of the cat, at every size and cat size.
local h = ...

local GuiService = game:GetService("GuiService")

local WashScreenRules = h.UIShim.require("ReplicatedStorage.Shared.WashScreenRules")
local ClawSnipRules = h.UIShim.require("ReplicatedStorage.Shared.ClawSnipRules")
local PhotoSpotRules = h.UIShim.require("ReplicatedStorage.Shared.PhotoSpotRules")

local FOV = 50 -- Effects/WashCamera's SCENE.fov
local SEAT = Vector3.new(0, 1.5, 0) -- the tub's floor (ScrubController SEAT_HEIGHT); the tub at the origin, front -Z
local PHOTO_SPOT = CFrame.new(-4.5, 0, -1) -- ScrubController PHOTO_SPOT, the tub at the origin
local PHOTO_HIT = Vector3.new(2.2, 3.4, 2.2) -- ScrubController PHOTO_HIT_SIZE
local LOOP = 1.2 -- seconds sampled: a loop of the slowest motion (the scrub's circle, 1.1 s)
-- Seconds a case waits for the finger to show before it counts as never shown: the wait once a minigame has been met
-- this session (ShowHowRules.IDLE_WAIT, 3 s; earlier scenes set the wash stages too) and the fade in, with room.
local SHOW_WAIT = 4
local SAMPLE = 0.05

-- Typical cat boxes in the tub (width, height, depth), studs
local CATS = {
	{ "small", Vector3.new(1.5, 2.1, 1.6) },
	{ "usual", Vector3.new(2.1, 3.0, 2.3) },
	{ "big", Vector3.new(2.9, 4.2, 3.2) },
}

local FLAGS = { "washShowHow", "stepHint", "hintOnCat", "showHand", "fingerHint", "pawSmall" }

local function camera()
	return workspace.CurrentCamera
end

-- A cat sitting in the tub: his box, his head and the wash camera on him. `turn` turns him (radians) after the camera
-- took his facing, as washSides does.
local function seat(size, turn)
	local middle = SEAT + Vector3.new(0, size.Y / 2, 0)
	local facing = Vector3.new(0, 0, -1)
	local distance = WashScreenRules.frontDistance(size.Y, FOV)
	local look = middle + Vector3.new(0, WashScreenRules.frontLookUp(distance, FOV), 0)
	local eyes = middle.Y + size.Y * 0.3
	local from = WashScreenRules.frontFrom(look, facing, distance, eyes)
	local cam = camera()
	cam.FieldOfView = FOV
	cam.CFrame = CFrame.lookAt(from, look)
	local box = CFrame.new(middle) * CFrame.Angles(0, turn or 0, 0)
	return {
		box = box,
		size = size,
		middle = middle,
		head = box:PointToWorldSpace(Vector3.new(0, size.Y * 0.3, -size.Z * 0.3)),
		toCamera = from - middle,
	}
end

-- A point on his box, in his own sizes (-0.5 to 0.5 each way, -Z his front)
local function on(cat, x, y, z)
	return cat.box:PointToWorldSpace(Vector3.new(x * cat.size.X, y * cat.size.Y, z * cat.size.Z))
end

-- His box on the screen, viewport pixels
local function rectOf(cat)
	local x1, y1, x2, y2 = math.huge, math.huge, -math.huge, -math.huge
	for _, sx in { -0.5, 0.5 } do
		for _, sy in { -0.5, 0.5 } do
			for _, sz in { -0.5, 0.5 } do
				local p = camera():WorldToViewportPoint(on(cat, sx, sy, sz))
				x1, y1 = math.min(x1, p.X), math.min(y1, p.Y)
				x2, y2 = math.max(x2, p.X), math.max(y2, p.Y)
			end
		end
	end
	return { x1 = x1, y1 = y1, x2 = x2, y2 = y2 }
end

local function finger()
	local layer = game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild("ShowHow")
	return if layer then layer:FindFirstChild("Finger") else nil
end

-- The fingertip in viewport pixels, or nil while the finger is hidden
local function tip()
	local holder = finger()
	if holder == nil or not holder.Visible then
		return nil
	end
	local inset = GuiService:GetGuiInset()
	return holder.AbsolutePosition + inset
end

-- The clock runs here, inside the scene: the gate gives a scene only 1.5 s, and these play many loops.
local function wait(seconds)
	h.UIShim.advance(seconds)
end

local NEAR = 40 -- px a tap's tip may wobble from its target (ShowHowRules.at's tap reach, with room)
local ROOM = 100 -- px from the screen's edges the whole finger needs: a target nearer the edge (or past it) gets slack

-- Plays the hint for LOOP seconds and lists where the tip left `rect` (when given) or the safe area, or, for a tap on
-- `near` (a world point on the screen), strayed from it.
local function sample(label, rect, misses, near)
	local size = camera().ViewportSize
	local inset = GuiService:GetGuiInset()
	local shown, outCat, outSafe = 0, 0, 0
	local worst = ""
	wait(SAMPLE) -- a frame for the new cat or camera to reach the finger
	local waited = 0
	while tip() == nil and waited < SHOW_WAIT do
		wait(SAMPLE)
		waited += SAMPLE
	end
	local t = 0
	while t < LOOP do
		local at = tip()
		if at then
			shown += 1
			if at.X < 0 or at.X > size.X or at.Y < inset.Y or at.Y > size.Y then
				outSafe += 1
				worst = string.format("(%d, %d)", at.X, at.Y)
			elseif
				rect and (at.X < rect.x1 or at.X > rect.x2 or at.Y < rect.y1 or at.Y > rect.y2)
			then
				outCat += 1
				worst = string.format(
					"(%d, %d) cat (%d, %d)-(%d, %d)",
					at.X,
					at.Y,
					rect.x1,
					rect.y1,
					rect.x2,
					rect.y2
				)
			elseif near then
				-- on the target, or at the screen's edge nearest it when it is at or past the edge
				local goal = camera():WorldToViewportPoint(near)
				local flat = Vector2.new(goal.X, goal.Y)
				local kept = Vector2.new(
					math.clamp(flat.X, ROOM, size.X - ROOM),
					math.clamp(flat.Y, inset.Y + ROOM, size.Y - ROOM)
				)
				if goal.Z > 0 and (flat - at).Magnitude > NEAR + (flat - kept).Magnitude then
					outCat += 1
					worst = string.format("(%d, %d) target (%d, %d)", at.X, at.Y, goal.X, goal.Y)
				end
			end
		end
		wait(SAMPLE)
		t += SAMPLE
	end
	if shown == 0 then
		table.insert(misses, label .. ": never shown")
	elseif outSafe > 0 then
		table.insert(
			misses,
			string.format("%s: off the screen %d of %d frames %s", label, outSafe, shown, worst)
		)
	elseif outCat > 0 then
		local what = if near then "off its target" else "off the cat"
		table.insert(
			misses,
			string.format("%s: %s %d of %d frames %s", label, what, outCat, shown, worst)
		)
	end
end

local function start(stage, meterStep)
	h.UIShim.setProjecting(true)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	h.UI.setWashStage(stage)
	h.UI.setWashMeter(0, meterStep)
end

local function report(name, misses)
	if #misses > 0 then
		-- one line, so the report keeps every miss
		error(
			"WashHints " .. name .. " (" .. #misses .. " misses): " .. table.concat(misses, "; "),
			0
		)
	end
end

-- A fur step (the scrub, lather, rinse or brush): `marks(cat)` lists the places its marks are left in, each a list
-- of points (nil for no marks: the lather and the brush aim at his body).
local function furScene(name, stage, meterStep, step, marks)
	return {
		name,
		function()
			local misses = {}
			local current = nil
			h.UI.setHintSpot(function()
				local c = current
				if c == nil then
					return nil
				end
				local spot = WashScreenRules.hintAnchor(
					step,
					c.spots,
					c.cat.middle,
					c.cat.size.Y,
					c.cat.head,
					c.cat.toCamera
				)
				return spot, c.cat.box, c.cat.size
			end)
			start(stage, meterStep)
			for _, entry in CATS do
				for _, turn in { 0, math.pi / 2 } do
					local cat = seat(entry[2], turn)
					local cases = if marks then marks(cat) else { body = {} }
					local keys = {}
					for key in cases do
						table.insert(keys, key)
					end
					table.sort(keys)
					for _, key in keys do
						current = { cat = cat, spots = cases[key] }
						local label = string.format(
							"%s cat%s, %s",
							entry[1],
							if turn ~= 0 then " turned" else "",
							key
						)
						sample(label, rectOf(cat), misses)
					end
				end
			end
			-- the picture left behind: the usual cat, from the front
			current = {
				cat = seat(CATS[2][2], 0),
				spots = if marks then { on(seat(CATS[2][2], 0), 0, 0, -0.5) } else {},
			}
			report(name, misses)
		end,
	}
end

return {
	scenes = {
		furScene("WashHintScrub", "dirty", "scrub", "scrub", function(cat)
			return {
				["front"] = { on(cat, 0.1, 0.1, -0.5) },
				["low on a front leg"] = { on(cat, -0.35, -0.42, -0.5) },
				["on his side"] = { on(cat, 0.5, 0, 0) },
				["by his face"] = { on(cat, 0, 0.3, -0.5) },
			}
		end),
		furScene("WashHintLather", "bath", "lather", "lather", nil),
		furScene("WashHintRinse", "bath", "rinse", "rinse", function(cat)
			return {
				["front"] = { on(cat, 0, 0, -0.5) },
				["under the water line"] = { on(cat, 0.2, -0.45, -0.45) },
				["on his side"] = { on(cat, -0.5, -0.1, 0) },
			}
		end),
		furScene("WashHintBrush", "clean", "brush", "brush", nil),
		{
			"WashHintClaws",
			function()
				local misses = {}
				local claw = nil
				h.UI.setClawSource(function()
					return claw, 30
				end)
				start("claws", "claws")
				for _, entry in CATS do
					local cat = seat(entry[2], 0)
					local wide = camera().CFrame
					for _, side in { -0.3, 0.3 } do
						claw = on(cat, side, -0.45, -0.5)
						local aim = ClawSnipRules.closeAim(claw)
						camera().CFrame =
							CFrame.lookAt(ClawSnipRules.closeEye(aim, wide.Position), aim)
						local label = string.format(
							"%s cat, %s paw",
							entry[1],
							if side < 0 then "left" else "right"
						)
						sample(label, nil, misses, claw)
					end
				end
				report("WashHintClaws", misses)
			end,
		},
		{
			"WashHintBow",
			function()
				local misses = {}
				local bow, goal = nil, nil
				h.UI.setBowSource(function()
					return bow, goal
				end)
				start("fluffed", nil)
				for _, entry in CATS do
					local cat = seat(entry[2], 0)
					local cam = camera()
					-- the bow where BowTableRules.front stands it: 0.72 of the screen down, 0.6 screen heights left of
					-- the middle, FRONT_CLEAR studs in front of the cat
					local size = cam.ViewportSize
					local depth = (cam.CFrame.Position - cat.middle).Magnitude - 3.2
					local forward = cam.CFrame.LookVector
					local f = (size.Y / 2) / math.tan(math.rad(FOV) / 2)
					local dx, dy =
						(size.X / 2 - 0.6 * size.Y) - size.X / 2, 0.72 * size.Y - size.Y / 2
					bow = cam.CFrame.Position
						+ forward * depth
						+ cam.CFrame.RightVector * (dx * depth / f)
						- cam.CFrame.UpVector * (dy * depth / f)
					goal = on(cat, 0, 0.5, -0.2)
					sample(entry[1] .. " cat", nil, misses)
				end
				report("WashHintBow", misses)
			end,
		},
		{
			"WashHintPhoto",
			function()
				local misses = {}
				local photo = nil
				h.UI.setHintSpot(function()
					return photo
				end)
				start("styled", nil)
				for _, entry in CATS do
					local cat = seat(entry[2], 0)
					local cam = camera()
					local size = cam.ViewportSize
					local inset = GuiService:GetGuiInset().Y
					local tub = CFrame.new()
					local foot = PhotoSpotRules.place(
						tub,
						PHOTO_SPOT.Position,
						PHOTO_HIT,
						cam.CFrame,
						FOV,
						size,
						inset,
						cat.box,
						cat.size
					)
					local rect = PhotoSpotRules.hitRect(tub, foot, PHOTO_HIT, cam.CFrame, FOV, size)
					local label = entry[1] .. " cat"
					if rect == nil or not PhotoSpotRules.fits(rect, size, inset) then
						table.insert(
							misses,
							if rect
								then string.format(
									"%s: camera tap box off the screen (%d, %d)-(%d, %d)",
									label,
									rect.x1,
									rect.y1,
									rect.x2,
									rect.y2
								)
								else label .. ": camera behind the view"
						)
					elseif not PhotoSpotRules.sideBySide(rect, rectOf(cat)) then
						table.insert(misses, label .. ": camera in front of the cat")
					end
					photo = PhotoSpotRules.hitMiddle(tub, foot, PHOTO_HIT)
					-- (issue 3202) with washNoWait the camera snaps by itself and HUD/ShowHow shows no "tap the
					-- camera" hint (issue 3150). Dev's switch state pins washNoWait on, so there only the camera's
					-- tap box is checked; the hint is checked at the default switches.
					if
						not game:GetService("ReplicatedStorage")
							:GetAttribute("UIGatePin_washNoWait")
					then
						sample(label, nil, misses, photo)
					end
				end
				report("WashHintPhoto", misses)
			end,
		},
	},
	close = function()
		h.UIShim.setProjecting(false)
		h.UI.setHintSpot(function()
			return nil
		end)
		h.UI.setClawSource(function()
			return nil, 0
		end)
		h.UI.setBowSource(function()
			return nil, nil
		end)
		for _, name in FLAGS do
			h.flag(name, false)
		end
		workspace.CurrentCamera.CFrame = CFrame.new(0, 10, 0)
		workspace.CurrentCamera.FieldOfView = 70
	end,
}
