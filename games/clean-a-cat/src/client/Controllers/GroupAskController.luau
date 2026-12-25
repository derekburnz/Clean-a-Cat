--!strict
-- GroupAskController: the group tile's client side (GroupAskRules, issue 4507, switch groupAsk). While the server says
-- the tile has the Starter Pack's spot (GroupAskDue) the HUD shows it (HUD/GroupTile). Only the player's tap on Join
-- opens Roblox's join prompt, through the gift's own GiftController.joinThenVerify; the X tells the server no. The
-- tile's first time on screen and both taps are reported.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GroupAskRules = require(Shared:WaitForChild("GroupAskRules"))
local GroupCratesRules = require(Shared:WaitForChild("GroupCratesRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local GroupAskController = {}

local player = Players.LocalPlayer
local gift: any = nil -- GiftController
local declined = false -- the X was tapped: the tile goes at once, before the server's answer
local told = false -- "shown" was sent this visit
local seenAt: number? = nil -- os.clock() when the tile first came on screen this visit

local function sync()
	local due = player:GetAttribute(GroupAskRules.ATTRIBUTE) == true and not declined
	UI.setGroupTile(if due
		then {
			boost = GroupAskRules.boosts(LiveFlags.isOn),
			crates = GroupCratesRules.count(LiveFlags.isOn),
		}
		else nil)
end

-- Seconds since the tile first came on screen this visit, or nil (NotifyAskController keeps its ask clear of it).
function GroupAskController.sinceSeen(): number?
	return if seenAt then os.clock() - seenAt else nil
end

function GroupAskController.Init(controllers: { [string]: any })
	gift = controllers.GiftController
end

function GroupAskController.Start()
	UI.onGroupTile({
		seen = function()
			if not told then
				told = true
				seenAt = os.clock()
				Remotes.event(GroupAskRules.REMOTE):FireServer("shown")
			end
		end,
		join = function()
			Remotes.event(GroupAskRules.REMOTE):FireServer("join")
			gift.joinThenVerify(true)
		end,
		no = function()
			declined = true
			Remotes.event(GroupAskRules.REMOTE):FireServer("no")
			sync()
		end,
	})
	player:GetAttributeChangedSignal(GroupAskRules.ATTRIBUTE):Connect(sync)
	-- (issue 4562) what a join gives follows the switches while the tile stands
	for _, flag in GroupAskRules.WORD_FLAGS do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(sync)
	end
	sync()
end

return GroupAskController
