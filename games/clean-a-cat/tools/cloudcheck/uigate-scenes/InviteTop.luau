--!nocheck
-- InviteTop (switch inviteTop, issue 3290; Derek 2026-12-16: "move invite friends into the top bar and change the
-- symbol to just be a simple 2 person outline like most roblox games use"): the HUD with every top right piece
-- showing, as HudDeclutter's scene. Before the switch: the friends picture in a dark circle left of the coin pill is
-- the invite. After: a two person outline circle first in the round row (the gear still last) and no friends circle
-- beside the coins. Each scene fails when its piece is missing or the old one still shows, not only on an overlap.
-- In dev's switch state (--devstate) the switch is pinned on, so the before scene checks nothing there.
local h = ...

local function all(on: boolean, friends: number)
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"topIconRow",
			"hudDeclutter",
			"petsIcon",
			"petsWindow",
			"catPass",
			"passButton",
			"questPassAwards",
			"checkinCard",
			"inviteChip",
			"friendBonus",
			"coinBand",
			"topRightClear",
			"questTracker",
			"dayEvents",
			"dayTheme",
			"dayLower",
			"eventIcons",
			"eventTimeLeft",
		}
	do
		h.flag(name, true)
	end
	h.flag("inviteTop", on)
	local me = game:GetService("Players").LocalPlayer
	me:SetAttribute("QuestsOpen", true)
	me:SetAttribute("CatPassSeason", 1)
	h.UI.setCoins(3783)
	h.UI.setFriends(friends)
	h.UI.setInvite(true)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local now = workspace:GetServerTimeNow()
	ReplicatedStorage:SetAttribute("DayEvent", "BigTips")
	ReplicatedStorage:SetAttribute("DayEventEnds", now + 2 * 3600 + 14 * 60)
end

-- the row button and the chip beside the coins, as the player has them now
local function pieces(): (GuiObject?, GuiObject?)
	local side = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
	local gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local chip: GuiObject? = nil
	for _, d in gui:GetDescendants() do
		if d.Name == "Friends" and d:IsA("Frame") and d:FindFirstChild("Chip") then
			chip = d
		end
	end
	return side.find("Invite"), chip
end

local function seen(piece: GuiObject?): boolean
	local at: Instance? = piece
	while at and at:IsA("GuiObject") do
		if not at.Visible then
			return false
		end
		at = at.Parent
	end
	return piece ~= nil and piece.AbsoluteSize.X > 0
end

local function moved(friends: number)
	all(true, friends)
	local button, chip = pieces()
	if not seen(button) then
		error("InviteTop: no Invite button in the top row")
	end
	if seen(chip) then
		error("InviteTop: the friends chip beside the coins still shows")
	end
	-- its size is the gate's own tap check, once the arrive motion (buttonArrive) has settled
	local says = (button :: GuiObject):GetAttribute("Says")
	if type(says) ~= "string" or not string.find(says, "Invite", 1, true) then
		error("InviteTop: the Invite button has no hint")
	end
end

return {
	scenes = {
		{
			-- before: the switch off, the chip is the invite and the row has no Invite button
			"InviteTopOff",
			function()
				all(false, 2)
				if
					game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_inviteTop") == true
				then
					return -- dev's switch state pins a switch dev has on: there is no "off" to look at
				end
				local button, chip = pieces()
				if seen(button) then
					error("InviteTop: the Invite button shows with the switch off")
				end
				if not seen(chip) then
					error("InviteTop: the chip is gone with the switch off")
				end
			end,
		},
		{
			"InviteTop",
			function()
				moved(0)
			end,
		},
		{
			"InviteTopFriends",
			function()
				moved(2)
			end,
		},
	},
	close = function()
		h.UI.setInvite(false)
		h.UI.setFriends(nil)
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		ReplicatedStorage:SetAttribute("DayEvent", nil)
		ReplicatedStorage:SetAttribute("DayEventEnds", nil)
		local me = game:GetService("Players").LocalPlayer
		me:SetAttribute("CatPassSeason", nil)
	end,
}
