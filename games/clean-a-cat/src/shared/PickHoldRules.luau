--!strict
-- PickHoldRules (switch pickHold, issue 3503; Derek 2026-12-17: "When you choose one of the cats from "my pick" don't
-- make it take it to tub instantly make it just pick it up"). With the switch on, a tap on a waiting cat's face on the
-- recap (recapPick) still walks the player to that cat and takes it, then stops: the cat stays in the arms and the
-- player carries it to the tub themselves. Next cat's fetch (nextCatCarry) still walks on to the tub.
--
-- Client only: CarryController reads it. Pure, so tests/specs/PickHoldRules.spec.luau covers it.
local PickHoldRules = {}

PickHoldRules.FLAG = "pickHold"

-- Whether the cat just lifted goes on to the tub by itself. `fetched`: a recap tap's fetch took it; `picked`: that
-- fetch came from a waiting cat's face, not Next cat; `on`: the switch.
function PickHoldRules.walksToTub(fetched: boolean, picked: boolean, on: boolean): boolean
	if not fetched then
		return false
	end
	return not (picked and on)
end

return PickHoldRules
