--!nocheck
-- KidWords (switch kidWords, issue 3146): the wash step line as one word beside its tool picture, on the perfume (the
-- last of seven steps on an Epic's bar) and on the bath's rinse half, and the perfume's new press and hold finger with
-- its bottle beside it, over a cat in the wash camera (as WashHints frames him). The hint scene fails when the finger
-- never shows, when its tip leaves the cat's box on the screen or the screen, or when the bottle does not show.
local h = ...

local GuiService = game:GetService("GuiService")

local WashScreenRules = h.UIShim.require("ReplicatedStorage.Shared.WashScreenRules")

local FOV = 50 -- Effects/WashCamera's SCENE.fov
local SEAT = Vector3.new(0, 1.5, 0)
local SHOW_WAIT = 4 -- seconds the finger may take to show (MEET_WAIT or IDLE_WAIT, then the fade)
local LOOP = 1.7 -- seconds sampled: one hold (KidWordsRules' 1.6 s) with room
local SAMPLE = 0.05
local CATS = {
	{ "small", Vector3.new(1.5, 2.1, 1.6) },
	{ "usual", Vector3.new(2.1, 3.0, 2.3) },
	{ "big", Vector3.new(2.9, 4.2, 3.2) },
}
local HINT_FLAGS =
	{ "kidWords", "washShowHow", "stepHint", "hintOnCat", "showHand", "fingerHint", "pawSmall" }

local function camera()
	return workspace.CurrentCamera
end

local function seat(size)
	local middle = SEAT + Vector3.new(0, size.Y / 2, 0)
	local distance = WashScreenRules.frontDistance(size.Y, FOV)
	local look = middle + Vector3.new(0, WashScreenRules.frontLookUp(distance, FOV), 0)
	local from =
		WashScreenRules.frontFrom(look, Vector3.new(0, 0, -1), distance, middle.Y + size.Y * 0.3)
	camera().FieldOfView = FOV
	camera().CFrame = CFrame.lookAt(from, look)
	return { box = CFrame.new(middle), size = size }
end

local function rectOf(cat)
	local x1, y1, x2, y2 = math.huge, math.huge, -math.huge, -math.huge
	for _, sx in { -0.5, 0.5 } do
		for _, sy in { -0.5, 0.5 } do
			for _, sz in { -0.5, 0.5 } do
				local p = camera():WorldToViewportPoint(
					cat.box:PointToWorldSpace(Vector3.new(sx, sy, sz) * cat.size)
				)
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

local function tip()
	local holder = finger()
	if holder == nil or not holder.Visible then
		return nil
	end
	return holder.AbsolutePosition + GuiService:GetGuiInset()
end

local function bottleShows()
	local holder = finger()
	local tool = if holder then holder:FindFirstChild("Tool", true) else nil
	return tool ~= nil and tool.Visible and tool.AbsoluteSize.X > 0
end

local function line(stage, meterStep)
	h.hud(true)
	h.flag("kidWords", true)
	h.UI.setCoins(999999)
	h.UI.setWashPlan({ "bath", "claws", "perfume" })
	h.UI.setWashStage(stage)
	h.UI.setWashMeter(0.4, meterStep)
end

return {
	scenes = {
		{
			"KidWordsLinePerfume",
			function()
				line("perfume", "perfume")
			end,
		},
		{
			"KidWordsLineRinse",
			function()
				line("bath", "rinse")
			end,
		},
		{
			"KidWordsPerfumeHint",
			function()
				local misses = {}
				local current = nil
				h.UI.setHintSpot(function()
					local c = current
					if c == nil then
						return nil
					end
					return c.box.Position, c.box, c.size
				end)
				h.UIShim.setProjecting(true)
				for _, name in HINT_FLAGS do
					h.flag(name, true)
				end
				h.UI.setWashPlan({ "perfume" })
				h.UI.setWashStage("perfume")
				h.UI.setWashMeter(0, "perfume")
				for _, entry in CATS do
					current = seat(entry[2])
					local rect = rectOf(current)
					local size = camera().ViewportSize
					local inset = GuiService:GetGuiInset()
					local waited = 0
					h.UIShim.advance(SAMPLE)
					while tip() == nil and waited < SHOW_WAIT do
						h.UIShim.advance(SAMPLE)
						waited += SAMPLE
					end
					local shown, off, bottle = 0, 0, false
					local t = 0
					while t < LOOP do
						local at = tip()
						if at then
							shown += 1
							bottle = bottle or bottleShows()
							if
								at.X < math.max(0, rect.x1)
								or at.X > math.min(size.X, rect.x2)
								or at.Y < math.max(inset.Y, rect.y1)
								or at.Y > math.min(size.Y, rect.y2)
							then
								off += 1
							end
						end
						h.UIShim.advance(SAMPLE)
						t += SAMPLE
					end
					if shown == 0 then
						table.insert(misses, entry[1] .. " cat: never shown")
					elseif off > 0 then
						table.insert(
							misses,
							string.format(
								"%s cat: off the cat %d of %d frames",
								entry[1],
								off,
								shown
							)
						)
					elseif not bottle then
						table.insert(misses, entry[1] .. " cat: no perfume bottle by the finger")
					end
				end
				if #misses > 0 then
					error(
						"KidWordsPerfumeHint ("
							.. #misses
							.. " misses): "
							.. table.concat(misses, "; "),
						0
					)
				end
			end,
		},
	},
	close = function()
		h.UIShim.setProjecting(false)
		h.UI.setHintSpot(function()
			return nil
		end)
		h.UI.setWashMeter(nil, nil)
		h.UI.setWashStage(nil)
		workspace.CurrentCamera.CFrame = CFrame.new(0, 10, 0)
		workspace.CurrentCamera.FieldOfView = 70
	end,
}
