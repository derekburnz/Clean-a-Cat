--!strict
-- InviteController: the friend chip's invite (switch inviteChip, issue 1776). It asks Roblox once whether this
-- account can send invites (SocialService:CanSendGameInviteAsync; some accounts and age groups cannot) and only then
-- lets the chip show its invite line. A tap on the chip opens Roblox's own invite window
-- (SocialService:PromptGameInvite). We never read, keep or show friend names, nothing opens by itself, and inviting
-- unlocks nothing: the friend bonus is VisitService's, paid for a friend who is in the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FriendViewRules = require(Shared:WaitForChild("FriendViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local InviteController = {}

local player = Players.LocalPlayer
local asked = false
local can = false
local PROMPT_GAP = 2 -- seconds between two prompts, so a double tap opens one window
local lastPrompt = -math.huge

-- Asks Roblox once, the first time the switch is on.
local function check()
	if asked or not LiveFlags.isOn(FriendViewRules.INVITE_FLAG) then
		return
	end
	asked = true
	task.spawn(function()
		local ok, allowed = pcall(function(): boolean
			return SocialService:CanSendGameInviteAsync(player)
		end)
		can = ok and allowed == true
		UI.setInvite(can)
	end)
end

function InviteController.Init(_controllers: { [string]: any }) end

function InviteController.Start()
	UI.onInvite(function()
		if not can or not LiveFlags.isOn(FriendViewRules.INVITE_FLAG) then
			return
		end
		local now = os.clock()
		if now - lastPrompt < PROMPT_GAP then
			return
		end
		lastPrompt = now
		pcall(function()
			SocialService:PromptGameInvite(player)
		end)
	end)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FriendViewRules.INVITE_FLAG)
		:Connect(check)
	check()
end

return InviteController
