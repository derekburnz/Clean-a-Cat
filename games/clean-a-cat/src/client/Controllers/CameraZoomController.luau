--!strict
-- CameraZoomController: caps how far the player can zoom the camera out (Derek's playtest, 2026-11-26: "lock zooming
-- out to not be too far so people can't zoom out and see map ends", issue 895). Behind the switch zoomCap, off by
-- default.
--
-- Roblox's own camera reads Player.CameraMaxZoomDistance: the furthest the scroll wheel, a pinch or the zoom keys can
-- take the camera from the character. While the switch is on this sets it to MAX_ZOOM (on join, on every respawn and
-- whenever the switch moves); a camera already further out comes in to the cap on its next step. Switching it off
-- puts back the value the player had before. A scripted shot (the opening, the wash view) sets its own camera and is
-- not touched. The spas are about to move further apart: MAX_ZOOM is the one number to tune.
--
-- (switch zoomNear, issue 4164) Derek's bug run, 2026-12-23: "the zoom out distance should capped out a little bit
-- further in". While zoomNear is on too, the cap is MAX_ZOOM_NEAR (32 studs) instead of MAX_ZOOM (40). At 32 the
-- view at the character is about 45 studs tall and 80 wide on a 16:9 PC window (97 wide on a phone), so a small
-- spa (44 studs) and a big one (56) still fit across. zoomNear alone does nothing: zoomCap is the cap's switch.
--
--   CameraZoomController.cap(on, before, near?) -> number   pure: the max zoom distance to set
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local CameraZoomController = {}

CameraZoomController.FLAG = "zoomCap"
-- Studs from the character. At 40 the whole spa fits on a phone screen with room around it, and the street's far
-- end and the map edge stay out of view. Keep it at or above MIN_ZOOM.
CameraZoomController.MAX_ZOOM = 40
CameraZoomController.FLAG_NEAR = "zoomNear"
CameraZoomController.MAX_ZOOM_NEAR = 32 -- studs, the cap while zoomNear is on (issue 4164); below MAX_ZOOM
CameraZoomController.MIN_ZOOM = 12 -- never cap tighter than this, so a bad tune can't glue the camera to the head

function CameraZoomController.cap(on: boolean, before: number, near: boolean?): number
	if not on then
		return before
	end
	local max = if near then CameraZoomController.MAX_ZOOM_NEAR else CameraZoomController.MAX_ZOOM
	return math.min(before, math.max(max, CameraZoomController.MIN_ZOOM))
end

function CameraZoomController.Init(_controllers: { [string]: any }) end

function CameraZoomController.Start()
	local player = Players.LocalPlayer
	local before = player.CameraMaxZoomDistance
	local function apply()
		player.CameraMaxZoomDistance = CameraZoomController.cap(
			LiveFlags.isOn(CameraZoomController.FLAG),
			before,
			LiveFlags.isOn(CameraZoomController.FLAG_NEAR)
		)
	end
	apply()
	player.CharacterAdded:Connect(apply)
	for _, flag in { CameraZoomController.FLAG, CameraZoomController.FLAG_NEAR } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(apply)
	end
end

return CameraZoomController
