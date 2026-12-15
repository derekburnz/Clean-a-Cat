--!strict
-- nextCatCarry: (issue 3127, Derek 2026-12-15: "the fun part of the game is meant to be the most polished frictionless
-- experience") with customerCarry on, Next cat (or the X) on a customer's recap also walks the player up to the front
-- waiting cat, takes it (the same RequestTakeCat) and walks them back to their own tub, where autoTubDrop (or the
-- walk's end) puts it in through the same RequestPlaceCat and its unchanged server checks. Any move of the stick or
-- keys, a jump or a window opening ends the walk and hands control back; the floor trail still leads. CarryController,
-- RecapController, Spa/AutoWalk, CarryRules.
return { default = "off" }
