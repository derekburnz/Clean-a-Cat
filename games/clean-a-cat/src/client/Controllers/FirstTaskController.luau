--!strict
-- FirstTaskController: tells the first-time pointer which spa task waits on the player (switch firstPointer, issue
-- 1583, Derek 2026-12-03: "all first steps of each new task ... point/show with a pointer animation what they need to
-- do until they start doing it"). The finger, its words and whether this save has met a task are Motion-FX's
-- (UI/HUD/ShowHow); this only names the task and its spot, and says when the player has done it.
--
-- It reads what the server already tells this device: the Player attribute CarryRules.ATTRIBUTE (a cat to take, or
-- in the arms). FirstTaskRules picks the one task. A task is done when the server's own answer shows it (the cat is
-- in the arms, the cat is in the tub), so a refused tap
-- never counts as met; and the tub only when the player's own "Put in tub" was asked, so a cat the server moved
-- itself never counts either. While the floor trail leads somewhere its own arrow does the pointing and the finger stays
-- away, and so it does while the player is already walking up or the cat is hopping in.
-- It only shows; it fires no remote and never does the task for the player.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local FirstTaskRules = require(Shared:WaitForChild("FirstTaskRules"))
local GoAffordRules = require(Shared:WaitForChild("GoAffordRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local GuideViewRules = require(Shared:WaitForChild("GuideViewRules"))
local HireLeadRules = require(Shared:WaitForChild("HireLeadRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Client = script.Parent.Parent
local FloorTrail = require(Client:WaitForChild("Spa"):WaitForChild("FloorTrail"))
local UI = require(Client:WaitForChild("UI"))

local FirstTaskController = {}

local player = Players.LocalPlayer
local carry: any = nil -- CarryController: where the cat to take and the tub's seat are
local shown: string? = nil -- the task the pointer was last told
local lastCarry: any = nil

local function attribute(name: string): unknown
	return player:GetAttribute(name)
end

-- (goAfford) a hire step's target is a helper, never a Build row
local function neverShort(_kind: string, _id: string): boolean
	return false
end

-- Where the task's finger taps, or nil while it should keep away.
local function spot(id: string): Vector3?
	if FloorTrail.target() ~= nil then
		return nil -- the trail's own arrow points the way
	end
	-- (hireLead, issue 3798) on a hire a helper step the arrow leads to Hire; no "Take the cat" meanwhile
	local step = GuideRules.stepNow(player:GetAttribute(GuideRules.AT_ATTRIBUTE), LiveFlags.isOn)
	if
		step ~= nil
		and HireLeadRules.leads(
			step.id,
			player:GetAttribute(GuideRules.READY_ATTRIBUTE),
			LiveFlags.isOn
		)
		-- (goAfford, issue 4295) while that arrow waits for coins, the finger shows how to earn them
		and not GoAffordRules.waits(
			GuideViewRules.target(step.id),
			attribute,
			neverShort,
			LiveFlags.isOn
		)
	then
		return nil
	end
	if id == FirstTaskRules.TAKE then
		return if carry then carry.takePoint() else nil
	elseif id == FirstTaskRules.TUB then
		return if carry then carry.tubPoint() else nil
	end
	return nil
end

local function refresh()
	local on = LiveFlags.isOn(FirstTaskRules.FLAG)
	local carryNow = player:GetAttribute(CarryRules.ATTRIBUTE)
	if on then
		local asked: boolean = carry ~= nil and carry.placeAsked() == true
		local did = FirstTaskRules.carried(lastCarry, carryNow, asked)
		if did then
			UI.taskDone(did)
			shown = nil -- the pointer dropped it: the next task is told afresh
		end
	end
	lastCarry = carryNow
	local id: string? = if on then FirstTaskRules.waiting(carryNow) else nil
	if id == shown and id ~= nil then
		return
	end
	shown = id
	if id then
		local mine: string = id
		UI.setTask(mine, function(): Vector3?
			return spot(mine)
		end)
	else
		UI.setTask(nil, nil)
	end
end

function FirstTaskController.Init(controllers: { [string]: any })
	carry = controllers.CarryController
end

function FirstTaskController.Start()
	player:GetAttributeChangedSignal(CarryRules.ATTRIBUTE):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FirstTaskRules.FLAG)
		:Connect(refresh)
	refresh()
end

return FirstTaskController
