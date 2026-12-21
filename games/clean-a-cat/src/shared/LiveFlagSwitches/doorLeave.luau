--!strict
-- doorLeave: (issue 3739, Derek 2026-12-21) in the walk-in spa a waiting owner who leaves (cat picked up, wait given
-- up, or pushed out by a newer one) stands up from their seat, walks across the lobby and out of the front door, and
-- fades on the street, instead of turning where they stand and walking off through the wall (Spa/OwnerPickup
-- doorOut, shared/DoorLeaveRules); client only; off by default
return { default = "off" }
