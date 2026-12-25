--!nocheck
-- WashNear (issue 4629, switch washNear; Derek 2026-12-25: "The minigame on mobile makes the cats feel a little too
-- zoomed out and hard to see", "make sure whatever you change for zoom level still shows everything needed"): the real
-- Spa/WashView's shot of a cat in the tub, held against the real HUD of the wash. On a phone it fails (a script error)
-- when the cat is not larger than the old shot made him, when his box runs under the wash bar, the task list or the
-- Give up button, when a stand of the tool table is off the screen, or when the middle of the photo camera's body, where
-- a thumb taps, is off the screen or under the list or the button. On a tablet, a computer and a console it fails when
-- the shot is not the old one. The cats are plain boxes in the sizes of the game's own (2.78 studs, half of them, to
-- 3.51); Studio stays the judge of the real models.
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local WashView = h.UIShim.require(CLIENT .. "Spa.WashView")
local WashCamera = h.UIShim.require(CLIENT .. "Effects.WashCamera")
local SpaLayout = h.UIShim.require("ReplicatedStorage.Shared.SpaLayout")
local PhotoSpotRules = h.UIShim.require("ReplicatedStorage.Shared.PhotoSpotRules")
local WashNearRules = h.UIShim.require("ReplicatedStorage.Shared.WashNearRules")
local WashScreenRules = h.UIShim.require("ReplicatedStorage.Shared.WashScreenRules")

local REASON = "washNearScene"
local FOV = 50
local SEAT = 1.5
local BOW = Vector3.new(1, 1, 0.4) -- a bow or a tool on its stand
local HEIGHTS = { 2.78, 3.0, 3.51 }
local FLAGS = { "washView", "washScreen", "calmCamera", "toolTableRight", "viewSteady", "washNear" }

local function find(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") then
			local at, seen = piece, true
			while at and at:IsA("GuiObject") do
				seen = seen and at.Visible
				at = at.Parent
			end
			if seen then
				return piece
			end
		end
	end
	return nil
end

-- A HUD piece's rectangle in viewport pixels
local function rectOf(name)
	local piece = find(name)
	if piece == nil then
		error(`washNear: the HUD's {name} does not show`, 0)
	end
	local at = piece.AbsolutePosition + game:GetService("GuiService"):GetGuiInset()
	local size = piece.AbsoluteSize
	return { x1 = at.X, y1 = at.Y, x2 = at.X + size.X, y2 = at.Y + size.Y }
end

local function meet(a, b)
	return a.x1 < b.x2 and b.x1 < a.x2 and a.y1 < b.y2 and b.y1 < a.y2
end

local function hud(stage, meter)
	h.hud(true)
	-- listTrim: finished steps leave the list, so at the photo it is short and clear of the camera
	for _, name in
		{
			"washChecklist",
			"kidWords",
			"phoneList",
			"oneList",
			"listTrim",
			"giveUp",
			"washTidy",
		}
	do
		h.flag(name, true)
	end
	h.UI.setWashStage(stage)
	h.UI.setWashPlan({ "bath", "claws" })
	h.UI.setWashMeter(0.4, meter)
	h.UI.setGiveUp(true, true)
	h.UIShim.advance(1)
end

local function frameOn(height)
	local tub = SpaLayout.tubSpot()
	local model = Instance.new("Model")
	local body = Instance.new("Part")
	body.Size = Vector3.new(2, height, 2)
	body.CFrame = tub * CFrame.new(0, SEAT + height / 2, 0)
	body.Parent = model
	model.PrimaryPart = body
	model.Parent = workspace
	WashView.frame(nil, model)
	return model, body, tub, WashView.shot()
end

local function check(stage, meter, photo)
	return function()
		for _, name in FLAGS do
			h.flag(name, true)
		end
		hud(stage, meter)
		local size = workspace.CurrentCamera.ViewportSize
		local phone = game:GetService("UserInputService").TouchEnabled and size.Y < 500
		local list, button = rectOf("StepList"), rectOf("GiveUp")
		local bar = if meter then rectOf("WashMeter") else nil
		local enter = WashCamera.enter
		WashCamera.enter = function()
			return {
				exit = function(done)
					if done then
						done()
					end
				end,
				destroy = function() end,
				moveTo = function() end,
				steer = function()
					return true
				end,
			}
		end
		local made = nil
		local ok, why = pcall(function()
			WashView.set(REASON, true)
			h.UIShim.advance(3)
			for _, height in HEIGHTS do
				local model, body, tub, eye = frameOn(height)
				made = model
				local name = `a {height} stud cat`
				local away = (eye.Position - body.Position).Magnitude
				local old = WashScreenRules.frontDistance(height, FOV)
				if WashView.near() ~= phone then
					error(`{name}: near is {WashView.near()} on this screen`, 0)
				end
				if not phone then
					if math.abs(away - old) > 0.5 then
						error(`{name}: {away} studs off, not the old {old}`, 0)
					end
				else
					if away > old * 0.95 then
						error(`{name}: {away} studs off, no nearer than the old {old}`, 0)
					end
					local cat =
						PhotoSpotRules.rectOf(eye, FOV, size, body.Position, body.CFrame, body.Size)
					for what, piece in { list = list, button = button, bar = bar } do
						if meet(cat, piece) then
							error(`{name} runs under the {what}`, 0)
						end
					end
					for _, stand in { -1.25, 0, 1.25 } do
						local at = tub
							* CFrame.new(-(4.4 + stand * 0.866), 2.7, -(0.6 + stand * 0.5))
						local rect = PhotoSpotRules.rectOf(eye, FOV, size, at.Position, tub, BOW)
						if rect == nil or rect.x2 > size.X or rect.y2 > size.Y then
							error(`{name}: the table's stand at {stand} is off the screen`, 0)
						end
					end
					if photo then
						local spot = Vector3.new(4.5, 0, -1)
						local foot = WashNearRules.photoSpot(tub, spot, eye, FOV, size)
						local rect = foot and WashNearRules.bodyRect(tub, foot, eye, FOV, size)
						if rect == nil then
							error(`{name}: no spot for the photo camera`, 0)
						end
						local x, y = (rect.x1 + rect.x2) / 2, (rect.y1 + rect.y2) / 2
						local thumb = { x1 = x - 22, y1 = y - 22, x2 = x + 22, y2 = y + 22 }
						if thumb.x1 < 0 or meet(thumb, list) or meet(thumb, button) then
							error(`{name}: the photo camera is covered at {x}, {y}`, 0)
						end
						if meet(rect, cat) then
							error(`{name}: the photo camera stands in front of him`, 0)
						end
					end
				end
				model:Destroy()
				made = nil
			end
		end)
		if made then
			made:Destroy()
		end
		pcall(function()
			WashView.frame(nil)
			WashView.set(REASON, false)
			h.UIShim.advance(3)
		end)
		WashCamera.enter = enter
		if not ok then
			error("washNear: " .. tostring(why), 0)
		end
	end
end

return {
	scenes = {
		{ "WashNearRinse", check("bath", "rinse", false) },
		{ "WashNearPhoto", check("styled", nil, true) },
	},
	close = function()
		h.UI.setGiveUp(false)
		h.flag("washNear", false)
	end,
}
