--!strict
-- SettledRules: the server's mark that a player's first session has settled (the Player attribute ATTRIBUTE), for
-- HUD pieces that must never show in the tutorial: the launch coin offer (switch coinOffer, issue 1807) and the
-- invite chip (switch inviteChip, issue 1776). Settled is CalmRules' own rule, the one the Starter Pack waits for:
-- the tutorial's time is up and the first cat is washed, or the cap of play has passed. The mark is kept only while
-- one of FLAGS is on. Pure; tests/specs/CoinOfferRules.spec.luau covers it.
local CalmRules = require(script.Parent:WaitForChild("CalmRules"))

local SettledRules = {}

SettledRules.ATTRIBUTE = "FirstSessionSettled" -- Player attribute: true once settled, nil before or while not wanted
SettledRules.FLAGS = table.freeze({ "coinOffer", "inviteChip" }) :: { string }

-- Whether any switch that reads the mark is on.
function SettledRules.wanted(isOn: (flag: string) -> boolean): boolean
	for _, flag in SettledRules.FLAGS do
		if isOn(flag) then
			return true
		end
	end
	return false
end

function SettledRules.settled(played: number, firstWash: boolean): boolean
	return CalmRules.settled(played, firstWash)
end

return table.freeze(SettledRules)
