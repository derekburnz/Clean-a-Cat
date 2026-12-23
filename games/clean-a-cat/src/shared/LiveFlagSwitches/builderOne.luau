--!strict
-- builderOne: (issue 4016; Derek, 2026-12-22: "only 1 build going but i have 2 builders 1 is just bugged in corner")
-- one builder is seen per build. The server draws one builder; on the owner's device his working copy
-- (Effects/BuilderRounds) stood beside the real one whenever the real one came back into view: after a redraw of the
-- spa mid-build his parts arrive after his Model, and only the parts there at that instant were hidden. With this on
-- the real builder is kept hidden while any copy of him is out (working, held by a finish scene or walking home),
-- parts that arrive late included; a copy nobody owns is removed; a finish scene that never gives the copy back loses
-- it after 20 seconds; and a build that was out of range gets its builder once the player is back. Client only,
-- cosmetic. Off by default; never on live without the owner's word.
return { default = "off" }
