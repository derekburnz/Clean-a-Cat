--!strict
-- BuyGuard: one place every buy button asks before it buys (switch buyGuard, issue 1234, BuyGuardRules). A spot is a
-- key such as "helper:Jo" or "build:tub"; a tap in it within BuyGuardRules.GUARD of the last one taken is ignored.
--
--   BuyGuard.take(spot)   true when this tap may buy (and starts the spot's wait); always true with the switch off
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuyGuardRules = require(Shared:WaitForChild("BuyGuardRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local BuyGuard = {}

local last: { [string]: number } = {}

function BuyGuard.take(spot: string): boolean
	if not LiveFlags.isOn(BuyGuardRules.FLAG) then
		return true
	end
	local now = os.clock()
	if not BuyGuardRules.allow(last[spot], now) then
		return false
	end
	last[spot] = now
	return true
end

return BuyGuard
