--!nocheck
-- HudReady (switch hudReady, issue 3872; Derek 2026-12-22: "my ui buttons was empty and is slowly loading in... this
-- should never happen"). HudReadyWait: while the HUD's pictures are awaited no menu button, top row circle or offer
-- shows. HudReady: they all show once the pictures are in, and every picture a button draws is one the HUD waits for
-- (PreloadRules.HUD_FIRST), so a new button cannot bring an empty one back. HudReadyLate: the wait is over and a
-- picture is still on its way: its button shows a stand-in, which goes when the picture lands.
-- (issue 3999; Derek 2026-12-22: "dev has random placeholder images on top of the proper images") Roblox turns a
-- picture's IsLoaded true with no changed signal, and the stand-ins and the count of pictures both waited on that
-- signal: the stand-ins never left and the HUD's wait always ran its full time. These two scenes give the pictures
-- the device's order (UIShim.latePictures: not in until written, and a write fires no signal). HudReadyCounts: a
-- picture that lands is counted as in and whoever waits is told. HudReadyLands: after a wait that ran out every menu
-- button has its stand-in, and once the pictures land no stand-in is left anywhere.
local h = ...

local SIDE = "StarterPlayer.StarterPlayerScripts.Client.UI.HUD."
local MENU =
	{ "Shop", "Build", "CatIndex", "Helpers", "Pets", "Quests", "Checkin", "CatPass", "Settings" }

local function need(name)
	return h.UIShim.require(SIDE .. name)
end

local function player()
	return game:GetService("Players").LocalPlayer
end

local function start()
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
			"catPass",
			"passButton",
			"passBanner",
			"checkinCard",
			"rewardsOne",
			"quests",
			"thumbClear",
			"hudReady",
		}
	do
		h.flag(name, true)
	end
	player():SetAttribute("QuestsOpen", true)
	player():SetAttribute("CatPassSeason", 1)
	h.UI.setCoins(29647)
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

local function pictures(button)
	local out = {}
	for _, d in button:GetDescendants() do
		if d:IsA("ImageLabel") and d.Name == "Icon" then
			table.insert(out, d)
		end
	end
	return out
end

-- A join's fetch of the HUD's pictures with every picture still coming down: the switch's flip starts it afresh.
-- Written straight to the switch's attribute, because dev's state pins the switch on and h.flag leaves it there.
local function lateJoin()
	h.UIShim.latePictures(true)
	start()
	local storage = game:GetService("ReplicatedStorage")
	storage:SetAttribute("LiveFlag_hudReady", false)
	storage:SetAttribute("LiveFlag_hudReady", true)
	h.UIShim.advance(0.1)
end

-- The pictures under `root` land the way Roblox lands them: IsLoaded true, no signal.
local function land(root)
	for _, d in root:GetDescendants() do
		if d:IsA("ImageLabel") then
			d.IsLoaded = true
		end
	end
end

local function covers(root)
	local out = {}
	for _, d in root:GetDescendants() do
		if d.Name == "Cover" then
			table.insert(out, d)
		end
	end
	return out
end

return {
	scenes = {
		{
			"HudReadyWait",
			function()
				start()
				need("PictureReady").force(true)
				h.UIShim.advance(0.1)
				for _, window in MENU do
					if seen(need("SideButtons").find(window)) then
						error(`HudReady: {window} shows before the HUD's pictures are in`)
					end
				end
			end,
		},
		{
			"HudReady",
			function()
				start()
				need("PictureReady").force(false)
				h.UIShim.advance(0.1)
				local rules = h.UIShim.require("ReplicatedStorage.Shared.PreloadRules")
				local list = rules.hudList(need("Icons").IMAGES)
				for _, window in MENU do
					local button = need("SideButtons").find(window)
					if not seen(button) then
						error(`HudReady: {window} is missing once the pictures are in`)
					end
					for _, label in pictures(button) do
						if not table.find(list, label.Image) then
							error(
								`HudReady: {window} draws a picture PreloadRules.HUD_FIRST does not list`
							)
						end
					end
				end
			end,
		},
		{
			"HudReadyLate",
			function()
				start()
				need("PictureReady").force(false)
				local box = Instance.new("Frame")
				box.Size = UDim2.fromOffset(60, 60)
				box.Position = UDim2.fromScale(0.5, 0.5)
				box.Parent = player().PlayerGui:FindFirstChild("HUD")
				local late = true
				local look = need("Icons").drawCovered("Shop", box, function()
					return late
				end)
				local icon = box:FindFirstChild("Icon")
				icon.IsLoaded = false
				look()
				if box:FindFirstChild("Cover") == nil then
					error("HudReady: a late picture has no stand-in")
				end
				icon.IsLoaded = true
				look()
				if box:FindFirstChild("Cover") ~= nil then
					error("HudReady: the stand-in stays over a picture that is in")
				end
				icon.IsLoaded = nil
				-- the Build button's picture is two pictures (buildName, issue 3982): each has its own stand-in
				late = true
				look = need("Icons").drawCovered("BuildHouse", box, function()
					return late
				end)
				for _, part in { "House", "Hammer" } do
					local place = box.Icon:FindFirstChild(part)
					place.Icon.IsLoaded = false
					look()
					if place:FindFirstChild("Cover") == nil then
						error(`HudReady: the Build picture's {part} has no stand-in while late`)
					end
					place.Icon.IsLoaded = true
					look()
					if place:FindFirstChild("Cover") ~= nil then
						error(`HudReady: the Build picture's {part} keeps its stand-in once in`)
					end
					place.Icon.IsLoaded = nil
				end
				box:Destroy()
			end,
		},
		{
			"HudReadyCounts",
			function()
				local ready = need("PictureReady")
				local told = 0
				ready.onChanged(function()
					told += 1
				end)
				lateJoin()
				local rules = h.UIShim.require("ReplicatedStorage.Shared.PreloadRules")
				local list = rules.hudList(need("Icons").IMAGES)
				local warm = player().PlayerGui:FindFirstChild("HudPictures")
				if warm == nil or #warm:GetChildren() ~= #list then
					error("HudReady: the join does not draw each of the HUD's pictures to fetch it")
				end
				for _, id in list do
					if ready.has(id) then
						error("HudReady: a picture still coming down is counted as in")
					end
				end
				local before = told
				land(warm)
				h.UIShim.advance(0.1)
				for _, id in list do
					if not ready.has(id) or ready.late(id) then
						error(
							"HudReady: a picture that landed is never counted as in (IsLoaded fires no signal)"
						)
					end
				end
				if told == before then
					error("HudReady: nobody is told that the HUD's pictures are in")
				end
			end,
		},
		{
			"HudReadyLands",
			function()
				lateJoin()
				need("PictureReady").force(false) -- the wait ran out with the pictures still on their way
				h.UIShim.advance(0.1)
				local gui = player().PlayerGui
				for _, window in { "Shop", "CatIndex", "Helpers", "Pets", "Quests" } do
					local button = need("SideButtons").find(window)
					if not seen(button) then
						error(`HudReady: {window} is missing once the wait is over`)
					end
					if #covers(button) == 0 then
						error(
							`HudReady: {window} shows no stand-in while its picture is on its way`
						)
					end
				end
				land(gui)
				h.UIShim.advance(0.1)
				local left = covers(gui)
				if #left > 0 then
					error(
						`HudReady: {#left} stand-ins stay over pictures that landed, the first at {left[1]:GetFullName()}`
					)
				end
			end,
		},
	},
	close = function()
		h.UIShim.latePictures(false)
		need("PictureReady").force(nil)
		player():SetAttribute("CatPassSeason", nil)
	end,
}
