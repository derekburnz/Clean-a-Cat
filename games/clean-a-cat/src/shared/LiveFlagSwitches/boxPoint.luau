--!strict
-- boxPoint: the opening's closed box gets one big bouncing arrow right on top of it, sized to the screen, that opens
-- the box when tapped, and an arrow at the screen's edge toward the box while it is off the screen (issue 4599; Derek,
-- 2026-12-25: "maybe put an arrow pointing at the box on top of it, so it's obvious"). Takes the place of boxArrow's
-- small one. All of it goes as the box opens. Read by Effects/OpeningScene and Controllers/OpeningController; the edge
-- arrow is openArrow's. Client only. First session change.
return { default = "off" }
