--!strict
-- HelperAwayService: pays what the hired helpers earned while the player was away, once, as the save loads (switch
-- helperAway, issue 2785; the numbers are HelperAwayRules'). The time away is the leave time the save loaded with
-- (DataService.lastSeenAtLoad), capped at a day; the load has already stamped lastSeen with the join time, so a rejoin
-- or a server that stops without releasing the save never pays the same hours twice. The coins go in the wallet at
-- once and their sum joins this visit's AwayCoins for the coin pill's tag (AwayService), with AwayHelpers set so the
-- tag shows the helpers' picture. No remote: the device only reads the attributes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AwayRules = require(Shared:WaitForChild("AwayRules"))
local HelperAwayRules = require(Shared:WaitForChild("HelperAwayRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local AwayService = require(script.Parent:WaitForChild("AwayService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local HelperAwayService = {}

local function onLoaded(player: Player, save: any)
	if not LiveFlags.isOn(HelperAwayRules.FLAG) or not LiveFlags.isOn(WorkerRules.FLAG) then
		return
	end
	local from = DataService.lastSeenAtLoad(player)
	if from == nil or player.Parent ~= Players then
		return
	end
	local coins = HelperAwayRules.coins(HelperAwayRules.levels(save.workers), os.time() - from)
	if coins <= 0 then
		return
	end
	save.coins += coins
	WalletService.show(player)
	Telemetry.economy(player, "coins", "source", coins, save.coins, "Gameplay", "HelperAway")
	if LiveFlags.isOn(AwayRules.FLAG) then
		player:SetAttribute(HelperAwayRules.ATTRIBUTE, true)
		AwayService.add(player, coins)
	else
		NetService.notice(player, `+{coins} coins: your helpers kept washing`, nil, "Helpers")
	end
end

function HelperAwayService.Init(_services: { [string]: any }) end

function HelperAwayService.Start()
	DataService.onLoaded:Connect(onLoaded)
end

return HelperAwayService
