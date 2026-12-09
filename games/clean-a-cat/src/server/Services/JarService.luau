--!strict
-- JarService: pays out what was left in the tip jar (issue 2311). The jar itself is gone from the game (Derek,
-- 2026-12-08: "remove the tips jar"), but a save from before may still hold coins in it. When such a save loads,
-- JarRules.leftover of it goes to the wallet once, the jar's save fields are emptied (the fields stay, so old saves
-- load) and a toast with a coin shows the number. No switch: paying out is always right, and an empty jar does
-- nothing. No remote. Safe to delete once no live save can still hold jar coins.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local JarRules = require(Shared:WaitForChild("JarRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local JarService = {}

-- Pays `save`'s jar once and empties it. Returns the coins paid.
function JarService.payOut(player: Player, save: any): number
	local paid = JarRules.leftover(save.jarCoins, save.jarTips)
	save.jarCoins = 0
	save.jarTips = nil
	if paid <= 0 then
		return 0
	end
	save.coins += paid
	WalletService.show(player)
	NetService.notice(player, `+{paid} coins from your old tip jar`, "info", "Coins")
	Telemetry.economy(player, "coins", "source", paid, save.coins, "Gameplay", "tip_jar_payout")
	return paid
end

function JarService.Init(_services: { [string]: any }) end

function JarService.Start()
	DataService.onLoaded:Connect(function(player: Player, save)
		JarService.payOut(player, save)
	end)
end

return JarService
