--!nocheck
-- ToastPlain (issue 3936, switch toastPlain): a notice with no picture is only its words, centred, with no empty block at
-- its left; one that wraps; and one with a picture right after a plain one, which has its tab back.
local h = ...

local function on()
	h.hud(true)
	for _, name in { "toastCards", "toastMiddle", "toastTop", "toastNear", "toastPlain" } do
		h.flag(name, true)
	end
	h.UI.setCoins(1240)
end

local function tab(shown: boolean)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local label = gui and gui:FindFirstChild("Toast", true)
	local piece = label and label:FindFirstChild("Tab")
	assert(
		piece and piece.Visible == shown,
		"the notice's tab should be " .. (if shown then "shown" else "hidden")
	)
end

return {
	scenes = {
		{
			"ToastPlain",
			function()
				on()
				h.UI.toast("Thanks! We read every one.", "info")
				tab(false)
			end,
		},
		{
			"ToastPlainLong",
			function()
				on()
				h.UI.toast(
					"That code has run out. Look on our page for the newest one to try",
					"info"
				)
				tab(false)
			end,
		},
		{
			"ToastPlainThenPicture",
			function()
				on()
				h.UI.toast("Thanks! We read every one.", "info")
				h.UIShim.advance(4)
				h.UI.toast("859 more coins to hire Sam", "warning")
				tab(true)
			end,
		},
	},
}
