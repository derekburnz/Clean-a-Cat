--!strict
-- AwayService: the coins earned while the player was away, summed for the HUD (AwayRules, switch awayCoins, issue
-- 1568). JarService and WindowService each call AwayService.add with what they just worked out as the save loaded;
-- nothing is paid here and nothing is saved. The sum sits on a Player attribute for this visit only, so a rejoin
-- starts from nothing. No remote: the device only reads the attribute.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AwayRules = require(Shared:WaitForChild("AwayRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local AwayService = {}

-- `coins` more were earned while `player` was away (a part of the total; anything not a positive number adds nothing).
function AwayService.add(player: Player, coins: number)
	if not LiveFlags.isOn(AwayRules.FLAG) or player.Parent ~= Players then
		return
	end
	player:SetAttribute(
		AwayRules.ATTRIBUTE,
		AwayRules.add(player:GetAttribute(AwayRules.ATTRIBUTE), coins)
	)
end

function AwayService.Init(_services: { [string]: any }) end

function AwayService.Start() end

return AwayService
