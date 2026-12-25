--!strict
-- stuckAfford: the idle hand (stuckPointer) never points at something the player cannot pay for yet (issue 4365; Derek
-- 2026-12-24: "don't keep showing arrow pointing to build for cat hotel unless they can afford it"). The Main Quest
-- card with its Go still shows; the hand waits for the coins, as the yellow arrow does. Needs stuckPointer and goAfford
-- (GoAffordRules.waits). Read by Controllers/StuckPointerController. Client only.
return { default = "off" }
