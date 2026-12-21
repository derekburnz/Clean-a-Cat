--!strict
-- doorWalk: (issue 3739, Derek 2026-12-21: "customers still coming in through wall and not through doors correctly
-- sometimes") customers walking into the walk-in spa go square through the doorway (WalkRules.route with
-- INTO_ATTRIBUTE: a step before and after it), and one still walking in when the line steps up keeps the doorway on
-- the new walk instead of walking straight through the front wall (FigureService step ups from where they are,
-- CustomerWalkController); server and client; off by default
return { default = "off" }
