--!nocheck
-- PhotoOneArrow (issue 4129, switch photoOneArrow; Derek, 2026-12-23: "no need 2 arrows for the camera tutorial
-- step"): the photo camera waits for its tap with its own arrow over it (Spa/PhotoTap), and the show-how finger
-- (UI/HUD/ShowHow) stays off it. The scene puts the camera up as ScrubController does, runs the photo stage past the
-- tip's wait and fails (a script error, which the gate counts) when the finger shows beside the arrow. Then it says
-- the arrow is not up and the finger must come, so a finger that never shows for another reason can not pass it.
local h = ...

local SPA = "StarterPlayer.StarterPlayerScripts.Client.Spa."
local PhotoTap = h.UIShim.require(SPA .. "PhotoTap")
local WashView = h.UIShim.require(SPA .. "WashView")

local SAMPLE = 0.05
local WATCH = 4 -- seconds: past the first meeting's wait and the 2 s idle wait, with the fade
local FLAGS = {
	"photoOneArrow",
	"photoTap",
	"tapArrow",
	"washView",
	"everyTip",
	"washShowHow",
	"stepHint",
	"hintOnCat",
	"showHand",
	"fingerHint",
	"pawSmall",
}

local function finger()
	local layer = game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild("ShowHow")
	local holder = if layer then layer:FindFirstChild("Finger") else nil
	return holder ~= nil and holder.Visible
end

-- Seconds until the finger shows, or nil when it never does in WATCH.
local function fingerAfter()
	local t = 0
	while t < WATCH do
		h.UIShim.advance(SAMPLE)
		t += SAMPLE
		if finger() then
			return t
		end
	end
	return nil
end

local function scene()
	if game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_calmTips") then
		return -- dev's switch state: calmTips (issue 5341) replaced this, scene CalmTips; the other sizes check it
	end
	h.hud(true)
	for _, flag in FLAGS do
		h.flag(flag, true)
	end
	local realActive, realShowing = WashView.active, PhotoTap.showing
	WashView.active = function()
		return true -- the scene has no wash camera: the player is at the tub
	end
	local folder = Instance.new("Folder")
	folder.Name = "PhotoOneArrowScene"
	folder.Parent = workspace
	local target = Instance.new("Part")
	target.Name = "Camera"
	target.Size = Vector3.new(1, 1, 1)
	target.Position = Vector3.new(0, 3, 0)
	target.CanQuery = true
	target.Parent = folder
	local camera = workspace.CurrentCamera
	camera.FieldOfView = 50
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 4, -10), target.Position)
	local ok, why = pcall(function()
		h.UI.setHintSpot(function()
			return target.Position, target.CFrame, target.Size
		end)
		h.UIShim.setProjecting(true)
		h.UI.setWashPlan({ "bath", "claws", "perfume" })
		h.UI.setWashStage("dirty")
		h.UI.setWashStage("styled")
		PhotoTap.show(target, nil)
		h.UIShim.advance(0.3)
		if not PhotoTap.showing() then
			error("photoOneArrow: the camera's own arrow is not up", 0)
		end
		local at = fingerAfter()
		if at ~= nil then
			error(
				string.format("photoOneArrow: a second arrow (the finger) at the camera after %.2f s", at),
				0
			)
		end
		if not PhotoTap.showing() then
			error("photoOneArrow: the camera's own arrow went while it waits", 0)
		end
		-- with no arrow over the camera the finger is the one tip left, and must come
		PhotoTap.showing = function()
			return false
		end
		if fingerAfter() == nil then
			error("photoOneArrow: no finger at the camera with its own arrow away", 0)
		end
	end)
	PhotoTap.showing = realShowing
	WashView.active = realActive
	PhotoTap.hide()
	folder:Destroy()
	if not ok then
		error(why, 0)
	end
end

return {
	scenes = {
		{ "PhotoOneArrow", scene },
	},
	close = function()
		h.UIShim.setProjecting(false)
		h.UI.setHintSpot(function()
			return nil
		end)
		h.UI.setWashStage(nil)
		workspace.CurrentCamera.CFrame = CFrame.new(0, 10, 0)
		workspace.CurrentCamera.FieldOfView = 70
	end,
}
