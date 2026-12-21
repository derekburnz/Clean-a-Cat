--!strict
-- takeFace: (issue 3732; Derek 2026-12-21: "the take button feels too sticky to last cat I am clearly infront of the
-- one on the right but its still hovering the left") the counter cat the Take button and its key take is the one the
-- player stands in front of and faces: measured along the floor with a small cost for a cat to the side, and it moves
-- to another cat once that one is TakeFaceRules.MARGIN (0.6) studs nearer, in place of takeSteady's 2 studs in a
-- straight line. Read by Controllers/CarryController (steadyPick). Needs takeSteady. Client only, first session.
-- Off: takeSteady's pick as before.
return { default = "off" }
