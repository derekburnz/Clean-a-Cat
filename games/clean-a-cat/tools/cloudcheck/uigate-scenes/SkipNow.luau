--!nocheck
-- SkipNow (issue 4178, switch skipNow; Derek 2026-12-23: "IF SKIPPING loading screen at start nothing loads even if a
-- player skips the ui especially and spa part of the game should pretty much instantly load"). The loading screen
-- covered the HUD's wait for its own pictures (hudReady), so after Skip the player stood in a game with no menu
-- buttons. SkipNowButtons plays that join: the pictures still coming down, the screen up, a press on Skip. It fails
-- (a script error, which the gate counts) unless the screen is gone, every menu button shows one frame later with a
-- stand-in over its late picture, the rest of the preload still waits for the pictures themselves, and no stand-in
-- is left once they land.
local h = ...

local SIDE = "StarterPlayer.StarterPlayerScripts.Client.UI.HUD."
local MENU = { "Shop", "Build", "CatIndex", "Helpers", "Pets", "Quests" }

local function need(name)
	return h.UIShim.require(SIDE .. name)
end

local function player()
	return game:GetService("Players").LocalPlayer
end

local function seen(piece)
	local at = piece
	while at and at:IsA("GuiObject") do
		if not at.Visible then
			return false
		end
		at = at.Parent
	end
	return piece ~= nil
end

local function count()
	local n = 0
	for _, window in MENU do
		if seen(need("SideButtons").find(window)) then
			n += 1
		end
	end
	return n
end

local function covers(root)
	local n = 0
	for _, d in root:GetDescendants() do
		if d.Name == "Cover" then
			n += 1
		end
	end
	return n
end

-- Every picture under `root` reads as the rig's default again: an earlier scene's landed pictures (HudReadyLands
-- writes them in) would otherwise read "in" here, and this scene's would for the ones after it.
local function unland(root)
	for _, d in root:GetDescendants() do
		if d:IsA("ImageLabel") then
			d.IsLoaded = nil
		end
	end
end

return {
	scenes = {
		{
			"SkipNowButtons",
			function()
				h.UIShim.latePictures(true)
				h.allButtons(true)
				for _, name in
					{
						"hudQuick",
						"hudPolish",
						"topIconRow",
						"hudDeclutter",
						"petsLeft",
						"petsWindow",
						"catsBook",
						"menuIcons",
						"quests",
						"hudReady",
						"loadingScreen",
						"skipClean",
						"skipNow",
					}
				do
					h.flag(name, true)
				end
				player():SetAttribute("QuestsOpen", true)
				-- a join's fetch with every picture still coming down (dev's state pins the switch: write it)
				local storage = game:GetService("ReplicatedStorage")
				storage:SetAttribute("LiveFlag_hudReady", false)
				storage:SetAttribute("LiveFlag_hudReady", true)
				unland(player():FindFirstChildOfClass("PlayerGui"))
				local ready = need("PictureReady")
				ready.force(true)
				h.UI.showLoading(40)
				h.UIShim.advance(0.1)
				if count() ~= 0 then
					error(
						"skipNow: menu buttons show under the loading screen before the pictures are in"
					)
				end
				local gui = player():FindFirstChildOfClass("PlayerGui")
				local front = gui:FindFirstChild("LoadingScreenFront")
				local skip = front and front:FindFirstChild("Skip", true)
				if skip == nil then
					error("skipNow: the loading screen has no Skip")
				end
				h.UIShim.fire(h.UIShim.eventOf(skip, "Activated"))
				h.UIShim.advance(1 / 60)
				if
					gui:FindFirstChild("LoadingScreenFront")
					or gui:FindFirstChild("LoadingScreenBack")
				then
					error("skipNow: Skip left the loading screen up")
				end
				local n = count()
				if n < #MENU then
					error(
						`skipNow: {n} of {#MENU} menu buttons one frame after Skip (they waited for their pictures)`
					)
				end
				for _, window in MENU do
					if covers(need("SideButtons").find(window)) == 0 then
						error(`skipNow: {window} shows no stand-in while its picture is on its way`)
					end
				end
				-- the pictures keep their head start: the rest of the join preload still waits for them
				local before = h.UIShim.now()
				ready.wait(0.5)
				if h.UIShim.now() - before < 0.4 then
					error(
						"skipNow: after Skip the rest of the preload no longer waits for the HUD's pictures"
					)
				end
				for _, d in gui:GetDescendants() do
					if d:IsA("ImageLabel") then
						d.IsLoaded = true
					end
				end
				h.UIShim.advance(0.1)
				local left = covers(gui)
				if left > 0 then
					error(`skipNow: {left} stand-ins stay over pictures that landed after Skip`)
				end
			end,
		},
	},
	close = function()
		h.UIShim.latePictures(false)
		unland(player():FindFirstChildOfClass("PlayerGui"))
		h.UI.showLoading(nil)
		need("PictureReady").force(nil)
	end,
}
