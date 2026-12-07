--!strict
-- FirstTaskController: tells the first-time pointer which spa task waits on the player (switch firstPointer, issue
-- 1583, Derek 2026-12-03: "all first steps of each new task ... point/show with a pointer animation what they need to
-- do until they start doing it"). The finger, its words and whether this save has met a task are Motion-FX's
-- (UI/HUD/ShowHow); this only names the task and its spot, and says when the player has done it.
--
-- It reads what the server already tells this device: the Player attributes CarryRules.ATTRIBUTE (a cat to take, or
-- in the arms) and JarRules.ATTRIBUTE (tips waiting). FirstTaskRules picks the one task. A task is done when the
-- server's own answer shows it (the cat is in the arms, the cat is in the tub, the jar is empty), so a refused tap
-- never counts as met; and the tub only when the player's own "Put in tub" was asked, so a cat the server moved
-- itself never counts either. While the floor trail leads somewhere its own arrow does the pointing and the finger stays
-- away, and so it does while the player is already walking up or the cat is hopping in.
-- It only shows; it fires no remote and never does the task for the player.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local FirstTaskRules = require(Shared:WaitForChild("FirstTaskRules"))
local JarRules = require(Shared:WaitForChild("JarRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local Client = script.Parent.Parent
local FloorTrail = require(Client:WaitForChild("Spa"):WaitForChild("FloorTrail"))
local UI = require(Client:WaitForChild("UI"))

local FirstTaskController = {}

local JAR_HEIGHT = 1 -- studs over the jar's spot, where its prompt sits (JarController)

local player = Players.LocalPlayer
local carry: any = nil -- CarryController: where the cat to take and the tub's seat are
local shown: string? = nil -- the task the pointer was last told
local lastCarry: any = nil
local lastCoins: any = nil

-- Where the task's finger taps, or nil while it should keep away.
local function spot(id: string): Vector3?
	if FloorTrail.target() ~= nil then
		return nil -- the trail's own arrow points the way
	end
	if id == FirstTaskRules.TAKE then
		return if carry then carry.takePoint() else nil
	elseif id == FirstTaskRules.TUB then
		return if carry then carry.tubPoint() else nil
	elseif id == FirstTaskRules.TIP then
		return SpaLayout.spot("SpotTipJar").Position + Vector3.new(0, JAR_HEIGHT, 0)
	end
	return nil
end

local function refresh()
	local on = LiveFlags.isOn(FirstTaskRules.FLAG)
	local carryNow = player:GetAttribute(CarryRules.ATTRIBUTE)
	local jarOn = LiveFlags.isOn(JarRules.FLAG)
	-- (switch jarFill, issue 1870) the finger shows only for a full jar; with the switch off, for any coins
	local coinsNow: number? = JarRules.ready(
		player:GetAttribute(JarRules.ATTRIBUTE),
		player:GetAttribute(JarRules.FILL_ATTRIBUTE),
		jarOn and LiveFlags.isOn(JarRules.FILL_FLAG)
	)
	if on then
		local asked: boolean = carry ~= nil and carry.placeAsked() == true
		local did = FirstTaskRules.carried(lastCarry, carryNow, asked)
		if did then
			UI.taskDone(did)
			shown = nil -- the pointer dropped it: the next task is told afresh
		end
		if jarOn and FirstTaskRules.collected(lastCoins, coinsNow) then
			UI.taskDone(FirstTaskRules.TIP)
			shown = nil
		end
	end
	lastCarry = carryNow
	lastCoins = coinsNow
	-- (tipHintOff, issue 1927, Derek 2026-12-06: "random collect the tip text on screen now and paw ... remove
	-- that") the jar is no task to point at any more: no "Collect the tip" words and no hand
	local jarTask = jarOn and not LiveFlags.isOn("tipHintOff")
	local id: string? = if on then FirstTaskRules.waiting(carryNow, coinsNow, jarTask) else nil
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
	player:GetAttributeChangedSignal(JarRules.ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(JarRules.FILL_ATTRIBUTE):Connect(refresh)
	for _, key in { FirstTaskRules.FLAG, JarRules.FLAG, JarRules.FILL_FLAG, "tipHintOff" } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. key)
			:Connect(refresh)
	end
	refresh()
end

return FirstTaskController
