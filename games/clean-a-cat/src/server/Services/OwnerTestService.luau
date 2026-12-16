--!strict
-- OwnerTestService: who is in owner test mode (OwnerTestRules, switch ownerTest, issue 1397). On join it works out,
-- on the server, whether the player may test (Studio, or the group's owner on the dev experience) and keeps the
-- answer here; the Player attribute OwnerTest shows it to the client for labels only, and is never read back.
--
--   OwnerTestService.isTester(player)   true while the switch is on and the player may test; PurchaseService and
--                                       PassService then grant at once instead of opening Roblox's prompt
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GiftRules = require(Shared:WaitForChild("GiftRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OwnerTestRules = require(Shared:WaitForChild("OwnerTestRules"))
local Products = require(Shared:WaitForChild("Products"))

local OwnerModeService = require(script.Parent:WaitForChild("OwnerModeService"))

local OwnerTestService = {}

local mayTest: { [Player]: boolean } = {}

function OwnerTestService.isTester(player: Player): boolean
	-- (ownerMode, issue 3385) owner mode off: a normal player, no test grants
	return mayTest[player] == true
		and LiveFlags.isOn(OwnerTestRules.FLAG)
		and not OwnerModeService.passesOff(player)
end

local function show(player: Player)
	local value = if OwnerTestService.isTester(player) then true else nil
	if player:GetAttribute(OwnerTestRules.ATTRIBUTE) ~= value then
		player:SetAttribute(OwnerTestRules.ATTRIBUTE, value)
	end
end

local function check(player: Player)
	local studio = RunService:IsStudio()
	local gameId = Products.currentGame()
	local rank = 0
	if not studio and gameId == Products.DEV_GAME_ID then
		local ok, result = pcall(function()
			return player:GetRankInGroup(GiftRules.GROUP_ID)
		end)
		rank = if ok and type(result) == "number" then result else 0
	end
	if player.Parent ~= Players then
		return
	end
	mayTest[player] = OwnerTestRules.allowed(gameId, Products.DEV_GAME_ID, studio, rank)
	show(player)
end

function OwnerTestService.Init(_services: { [string]: any }) end

function OwnerTestService.Start()
	Players.PlayerAdded:Connect(check)
	for _, player in Players:GetPlayers() do
		task.spawn(check, player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		mayTest[player] = nil
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. OwnerTestRules.FLAG)
		:Connect(function()
			for player in mayTest do
				show(player)
			end
		end)
end

return OwnerTestService
