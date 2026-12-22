--!strict
-- WaitCarrierRules: the waiting owner's carrier on the floor (switch waitCarrier, issue 2536). Derek, 2026-12-09:
-- "make it so they sit their cat crate on the ground and after a wash the cat is happy and goes and curls up in the
-- crate and the customer walks out of store", and "with the customer in waiting area if a cat is dropped just make it
-- so it walks to owner right away (if it gets stuck just have it fade out after a bit into the crate)".
--
-- With the switch on, an owner who waits at a seat (waitSeats) sets their carrier on the floor in front of their feet,
-- its door to the room, once they reach the seat. When the cat's wash is done it walks straight to that carrier (the
-- owner stays seated: no walk to the pickup end), curls up in it, hearts go up, and after CURL_SECONDS the owner picks
-- it up and walks out. If the cat has not reached the carrier STUCK_SECONDS after it set off, it is put in the carrier
-- anyway (the walk copy has gone by then: CatWalkOut's longest walk is shorter). An owner who stands beside the seats
-- (more owners than seats) keeps the carrier on their arm and is met at the pickup end as before.
-- Client only and cosmetic, as Spa/OwnerPickup is. Pure, so tests/specs/WaitCarrierRules.spec.luau covers it.
--
-- (switch oneCrate, issue 3934; Derek 2026-12-22: "don't show idle animation of customer holding a crate since its
-- alrdy on ground while they are in waiting seats") While the carrier is on the floor the one on the arm is hidden with
-- its own Transparency (hideHand, showHand), not LocalTransparencyModifier: the wash screen keeps that value of
-- everything round the tub and puts it back when it closes, so a carrier set down during a wash showed in the hand
-- again beside the one on the floor.
local WaitCarrierRules = {}

WaitCarrierRules.FLAG = "waitCarrier"
WaitCarrierRules.ONE_FLAG = "oneCrate"
WaitCarrierRules.ASSET = "CleanACat_Prop_Carrier" -- Model-Agent's carrier: pivot at its base, door to its front (-Z)
WaitCarrierRules.NAME = "WaitCarrier" -- the floor carrier's name, in OwnerPickup's folder
WaitCarrierRules.AHEAD = 1.5 -- studs in front of the owner's feet where the carrier's middle stands
WaitCarrierRules.CAT_GAP = 1.6 -- studs in front of the carrier's middle where the walking cat stops
WaitCarrierRules.CURL_SECONDS = 1.2 -- the cat curled up in the carrier before the owner picks it up
WaitCarrierRules.STUCK_SECONDS = 7 -- the walk has not arrived by then: the cat goes in the carrier anyway
WaitCarrierRules.CAT_SCALE = 0.7 -- the carrier's own CatScale, when it has none

-- Where the carrier stands for an owner standing at `stand` (their feet, facing the way the seat does, `look`):
-- AHEAD in front of them on the floor, its door facing the same way, so the cat comes to it from the room.
function WaitCarrierRules.place(stand: Vector3, look: Vector3): (Vector3, Vector3)
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = if flat.Magnitude > 1e-4 then flat.Unit else Vector3.new(0, 0, 1)
	return stand + flat * WaitCarrierRules.AHEAD, flat
end

-- Where the walking cat stops for a carrier at `at` with its door facing `look`: CAT_GAP in front of the door.
function WaitCarrierRules.catStop(at: Vector3, look: Vector3): Vector3
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = if flat.Magnitude > 1e-4 then flat.Unit else Vector3.new(0, 0, 1)
	return at + flat * WaitCarrierRules.CAT_GAP
end

-- Whether an owner is met at their carrier: the switch on and a carrier of theirs on the floor.
function WaitCarrierRules.metAtCarrier(on: boolean, hasCarrier: boolean): boolean
	return on and hasCarrier
end

-- (oneCrate) Hides `items` (the parts and decals of the carrier on the arm) and returns the Transparency each had.
function WaitCarrierRules.hideHand(items: { any }): { [any]: number }
	local was: { [any]: number } = {}
	for _, item in items do
		was[item] = item.Transparency
		item.Transparency = 1
	end
	return was
end

-- (oneCrate) Puts back what hideHand returned.
function WaitCarrierRules.showHand(was: { [any]: number })
	for item, seen in was do
		item.Transparency = seen
	end
end

return table.freeze(WaitCarrierRules)
