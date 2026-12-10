--!nocheck
-- CameraLook (issue 2793, switch cameraLook): the Settings card while camera mode is on, with the Time of day and Zoom
-- rows under Camera mode, closed and then with the Time of day list open over the card.
local h = ...

local function cameraMode()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.CameraMode")
end

local function settingsCard()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Settings")
end

local function open()
	h.hud(true)
	h.flag("settingsCard", true)
	h.flag("settingsGrid", true)
	h.flag("settingsDropdowns", true)
	h.flag("cameraMode", true)
	h.flag("cameraLook", true)
	-- the shim has no core UI calls: camera mode's own hiding is not what this scene checks
	local starter = game:GetService("StarterGui")
	if starter.GetCoreGuiEnabled == nil then
		starter.GetCoreGuiEnabled = function()
			return true
		end
		starter.SetCoreGuiEnabled = function() end
	end
	cameraMode().set(true)
	h.UI.open("Settings")
end

return {
	scenes = {
		{
			"CameraLookRows",
			function()
				open()
			end,
		},
		{
			"CameraLookTimeList",
			function()
				open()
				settingsCard().showDropList("cameraTime", true)
			end,
		},
	},
	close = function()
		cameraMode().setTime("auto")
		cameraMode().set(false)
	end,
}
