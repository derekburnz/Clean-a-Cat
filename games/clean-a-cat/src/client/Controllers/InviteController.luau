--!strict
-- InviteController: the invite chip (switch inviteChip, issue 1776; FriendViewRules). The HUD's friend chip becomes
-- a button that opens Roblox's own invite window. This asks Roblox once whether the player can send invites at all
-- (CanSendGameInviteAsync: some accounts and age groups cannot, and they keep the plain chip), reads the server's
-- mark that the first session has settled, and opens the window only on the player's own tap. It tells the server
-- once a session that the chip showed, and each time the window was opened (ReportInvite), for Growth's events.
-- Nothing opens by itself and no friend's name is read here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FriendViewRules = require(Shared:WaitForChild("FriendViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SettledRules = require(Shared:WaitForChild("SettledRules"))
local VisitRules = require(Shared:WaitForChild("VisitRules"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local InviteController = {}

local player = Players.LocalPlayer
local canInvite: boolean? = nil -- Roblox's answer, asked once; nil until it comes
local checking = false
local toldShown = false

local function invites(): boolean
	return FriendViewRules.invites(
		player:GetAttribute(VisitRules.FRIENDS_ATTRIBUTE),
		canInvite == true,
		player:GetAttribute(SettledRules.ATTRIBUTE) == true,
		LiveFlags.isOn
	)
end

local function refresh()
	if LiveFlags.isOn(FriendViewRules.INVITE_FLAG) and canInvite == nil and not checking then
		checking = true
		task.spawn(function()
			local ok, result = pcall(function()
				return SocialService:CanSendGameInviteAsync(player)
			end)
			canInvite = ok and result == true
			refresh()
		end)
	end
	local on = invites()
	UI.setInvite(on)
	if on and not toldShown then
		toldShown = true
		Remotes.event(FriendViewRules.INVITE_REMOTE):FireServer("shown")
	end
end

function InviteController.Init(_controllers: { [string]: any }) end

function InviteController.Start()
	UI.onInvite(function()
		if not invites() then
			return
		end
		-- only this tap opens Roblox's window
		if pcall(function()
			SocialService:PromptGameInvite(player)
		end) then
			Remotes.event(FriendViewRules.INVITE_REMOTE):FireServer("opened")
		end
	end)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FriendViewRules.INVITE_FLAG)
		:Connect(refresh)
	player:GetAttributeChangedSignal(VisitRules.FRIENDS_ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(SettledRules.ATTRIBUTE):Connect(refresh)
	refresh()
end

return InviteController
