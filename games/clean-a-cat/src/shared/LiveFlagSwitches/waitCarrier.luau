--!strict
-- waitCarrier: (issue 2536, Derek 2026-12-09) an owner who waits at a seat in the waiting area sets their carrier on
-- the floor in front of them; when the wash is done their clean cat walks straight to it (they stay seated), curls up
-- in it with hearts, and after a moment they pick it up and walk out; a cat whose walk has not arrived after a few
-- seconds is put in the carrier anyway; an owner standing beside the seats keeps the old pickup at the door
-- (WaitCarrierRules, Spa/OwnerPickup); needs ownerPickup, waitLeft and waitSeats (waitWindow puts the seats in the
-- walk-in spa); client only; off by default
return { default = "off" }
