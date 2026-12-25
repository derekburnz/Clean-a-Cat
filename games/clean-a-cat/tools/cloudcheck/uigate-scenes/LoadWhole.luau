--!nocheck
-- LoadWhole (issue 4555, switch loadWhole; Derek 2026-12-25: "sometimes loading screen finishes without skipping before
-- everything (mostly ui is needed) is actually loaded"). LoadWholeWaits plays a returning player's slow join on the
-- real screen: the save in, then the controllers, the server's first state, the HUD's pictures and the menu buttons,
-- each a while later. It fails (a script error, which the gate counts) if the screen leaves before the last of them,
-- or stays after it. LoadWholeLimit leaves the server's state out for good: the screen must still go. LoadWholeFirst
-- is a first join: it goes at once when the server's state is in, with no wait for pictures.
local h = ...

local UI = "StarterPlayer.StarterPlayerScripts.Client.UI."

local function need(name)
	return h.UIShim.require(UI .. name)
end

local function player()
	return game:GetService("Players").LocalPlayer
end

local function up()
	return player():FindFirstChildOfClass("PlayerGui"):FindFirstChild("LoadingScreenFront") ~= nil
end

local function expectUp(want, when)
	if up() ~= want then
		error(`loadWhole: the loading screen {if want then "left" else "is still up"} {when}`)
	end
end

-- Plays until the frames themselves add up to `seconds`. The limit counts frames, and late in a full run the scenes
-- before this one leave the shim's clock running ahead of them (22 s on the clock held 20 s of frames), so a wait on the
-- clock alone ended before the limit did.
local function frames(seconds)
	local played = 0
	local count = game:GetService("RunService").RenderStepped:Connect(function(dt)
		played += dt
	end)
	for _ = 1, 4 * seconds do
		if played >= seconds then
			break
		end
		h.UIShim.advance(math.min(1, seconds - played))
	end
	count:Disconnect()
end

local function join(visits)
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"topIconRow",
			"hudDeclutter",
			"firstCalm",
			"hudReady",
			"loadingScreen",
			"skipClean",
			"saveWait",
			"saveCreep",
			"saveSlow",
			"joinFast",
			"loadWhole",
		}
	do
		h.flag(name, true)
	end
	need("JoinReady").reset()
	need("HUD.PictureReady").force(true)
	local content = game:GetService("ContentProvider")
	content.RequestQueueSize = 40 -- the street's own downloads: never what the screen waits for
	rawset(game, "IsLoaded", function()
		return true
	end)
	player():SetAttribute("Visits", nil)
	player():SetAttribute("FirstCatWashed", nil)
	h.UI.setFirstCalm(true)
	need("LoadingScreen").again(player():FindFirstChildOfClass("PlayerGui"))
	h.UIShim.advance(35) -- a save slower than SAVE_MAX_SECONDS
	expectUp(true, "before the save was in")
	player():SetAttribute("Visits", visits)
end

return {
	scenes = {
		{
			"LoadWholeWaits",
			function()
				join(4)
				h.UIShim.advance(3)
				expectUp(true, "before the controllers had started")
				need("JoinReady").started()
				h.UIShim.advance(3)
				expectUp(true, "before the server had sent the player's state")
				need("JoinReady").sent()
				h.UIShim.advance(3)
				expectUp(true, "before the HUD's pictures were in")
				player():SetAttribute("FirstCatWashed", true)
				need("HUD.PictureReady").force(false)
				h.UIShim.advance(3)
				expectUp(true, "before the menu buttons showed")
				h.UI.setFirstCalm(false)
				h.UIShim.advance(2)
				expectUp(false, "2 s after everything was in")
				if not need("JoinReady").menuShown() then
					error("loadWhole: no menu button shows as the loading screen leaves")
				end
			end,
		},
		{
			"LoadWholeLimit",
			function()
				join(4)
				need("JoinReady").started()
				local most =
					h.UIShim.require("ReplicatedStorage.Shared.LoadWholeRules").MOST_SECONDS
				frames(most - 2)
				expectUp(true, "before its limit")
				frames(4)
				expectUp(false, "past its limit")
			end,
		},
		{
			"LoadWholeFirst",
			function()
				join(1)
				h.UIShim.advance(2)
				expectUp(true, "before a first join's state was in")
				need("JoinReady").started()
				need("JoinReady").sent()
				h.UIShim.advance(1)
				expectUp(false, "1 s after a first join's state was in")
			end,
		},
	},
	close = function()
		h.UI.showLoading(nil)
		local content = game:GetService("ContentProvider")
		content.RequestQueueSize = nil
		rawset(game, "IsLoaded", nil)
		need("HUD.PictureReady").force(nil)
		need("JoinReady").reset()
		h.UI.setFirstCalm(false)
		player():SetAttribute("FirstCatWashed", nil)
		player():SetAttribute("Visits", 1)
	end,
}
