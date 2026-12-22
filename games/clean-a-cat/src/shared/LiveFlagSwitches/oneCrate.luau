--!strict
-- oneCrate: (issue 3934, Derek 2026-12-22) an owner sitting in the waiting area with their carrier on the floor never
-- shows a second one in the hand: the arm's carrier is hidden with its own Transparency, which the wash screen does not
-- put back when it closes (WaitCarrierRules, Spa/OwnerPickup). Needs waitCarrier; client only; off by default
return { default = "off" }
