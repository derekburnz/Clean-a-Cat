--!strict
-- GroupAskController: the group tile's client side (GroupAskRules, issue 4507, switch groupAsk). While the server says
-- the tile has the Starter Pack's spot (GroupAskDue) the HUD shows it (HUD/GroupTile). Only the player's tap on Join
-- opens Roblox's join prompt, through the gift's own GiftController.joinThenVerify; the X tells the server no. The
-- tile's first time on screen and both taps are reported.
-- With the switch groupGift (issue 4748) the tile is the FREE gift: its tap opens the reward card (UI/GroupGiftCard),
-- whose Claim is the Join, and the server's answer shows on that card. The card goes when the offer does (paid, on its
-- way, or no longer due); closing it leaves the gift on the screen.
-- (groupGiftClear, issue 4981) It waits until the lit Helpers button of the first Hire Jo quest has gone for good.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FreeRewardRules = require(Shared:WaitForChild("FreeRewardRules"))
local GiftRules = require(Shared:WaitForChild("GiftRules"))
local GroupAskRules = require(Shared:WaitForChild("GroupAskRules"))
local GroupCratesRules = require(Shared:WaitForChild("GroupCratesRules"))
local GroupGiftRules = require(Shared:WaitForChild("GroupGiftRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local GroupAskController = {}

local player = Players.LocalPlayer
local gift: any = nil -- GiftController
local spot: any = nil -- HireSpotController
local declined = false -- the X was tapped: the tile goes at once, before the server's answer
local told: { [string]: boolean } = {} -- "shown" and "open", each sent once a visit
local seenAt: number? = nil -- os.clock() when the tile first came on screen this visit
local ignoredFor = 0 -- (packAfterGift) seconds on screen since the last tap (GroupAskRules.ignored)
local claims = 0 -- (groupGift) taps on Claim so far: only the last one's answer counts

local function sync()
	local due = player:GetAttribute(GroupAskRules.ATTRIBUTE) == true and not declined
	local gifts = due and GroupAskRules.gifts(LiveFlags.isOn)
	local crates = GroupCratesRules.count(LiveFlags.isOn)
	if gifts then
		local paid = player:GetAttribute(FreeRewardRules.LIKE_CLAIMED_ATTRIBUTE) == true
		UI.setGroupGift(
			GroupGiftRules.rewards(
				crates,
				if paid then nil else FreeRewardRules.LIKE_COINS,
				LiveFlags.isOn
			)
		)
	else
		UI.close(GroupGiftRules.WINDOW)
	end
	local waits = gifts and spot ~= nil and GroupGiftRules.waits(spot.ahead(), LiveFlags.isOn)
	UI.setGroupTile(if due and not waits
		then {
			boost = GroupAskRules.boosts(LiveFlags.isOn),
			crates = crates,
			gift = gifts,
		}
		else nil)
end

local function tellOnce(report: GroupAskRules.Report)
	if not told[report] then
		told[report] = true
		Remotes.event(GroupAskRules.REMOTE):FireServer(report)
	end
end

local function join(closed: ((asked: boolean) -> ())?)
	ignoredFor = 0
	Remotes.event(GroupAskRules.REMOTE):FireServer("join")
	gift.joinThenVerify(true, closed)
end

-- (groupGift) The card's Claim: Roblox's prompt, then the server's own look at the group, answered on the card. A tap
-- while the prompt is on its way does nothing: it opens no second one, so nothing would answer it.
local function claim()
	if not gift.canJoin() then
		return
	end
	claims += 1
	local mine = claims
	UI.groupGiftNote("checking")
	join(function(asked: boolean)
		if mine ~= claims then
			return
		end
		if not asked then
			UI.groupGiftNote("notYet") -- the prompt was closed without a join
			return
		end
		-- a server that gives the same answer as before changes no attribute
		task.delay(GroupGiftRules.ANSWER_SECONDS, function()
			if mine == claims then
				UI.groupGiftNote("notYet")
			end
		end)
	end)
end

local function answered()
	local answer = player:GetAttribute(GiftRules.VERIFY_ATTRIBUTE)
	if answer == "joined" then
		claims += 1
		UI.close(GroupGiftRules.WINDOW) -- the gift is in: the notice says what came
	elseif answer == "notYet" then
		claims += 1
		UI.groupGiftNote("notYet")
	end
end

-- Seconds since the tile first came on screen this visit, or nil (NotifyAskController keeps its ask clear of it).
function GroupAskController.sinceSeen(): number?
	return if seenAt then os.clock() - seenAt else nil
end

function GroupAskController.Init(controllers: { [string]: any })
	gift = controllers.GiftController
	spot = controllers.HireSpotController
end

function GroupAskController.Start()
	UI.onGroupTile({
		seen = function()
			if seenAt == nil then
				seenAt = os.clock()
			end
			tellOnce("shown")
		end,
		join = function()
			join()
		end,
		no = function()
			declined = true
			Remotes.event(GroupAskRules.REMOTE):FireServer("no")
			sync()
		end,
		open = function()
			ignoredFor = 0
			UI.groupGiftNote(nil)
			UI.open(GroupGiftRules.WINDOW)
			tellOnce("open")
		end,
	})
	UI.onGroupGiftClaim(claim)
	player:GetAttributeChangedSignal(GroupAskRules.ATTRIBUTE):Connect(sync)
	player:GetAttributeChangedSignal(FreeRewardRules.LIKE_CLAIMED_ATTRIBUTE):Connect(sync)
	player:GetAttributeChangedSignal(GiftRules.VERIFY_ATTRIBUTE):Connect(answered)
	-- (issue 4562) what a join gives follows the switches while the tile stands
	for _, flag in GroupAskRules.WORD_FLAGS do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(sync)
	end
	for _, flag in { GroupGiftRules.CLEAR_FLAG, GroupGiftRules.TAP_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(sync)
	end
	if spot then
		spot.onAhead(sync)
	end
	sync()
	-- (packAfterGift, issue 5143) the seconds it is really on this screen: never in a wash or under a window
	task.spawn(function()
		while true do
			local passed = task.wait(1)
			if LiveFlags.isOn(GroupAskRules.PASS_FLAG) then
				local tell
				ignoredFor, tell = GroupAskRules.ignored(ignoredFor, UI.groupTileShown(), passed)
				if tell then
					Remotes.event(GroupAskRules.REMOTE):FireServer("ignored")
				end
			end
		end
	end)
end

return GroupAskController
