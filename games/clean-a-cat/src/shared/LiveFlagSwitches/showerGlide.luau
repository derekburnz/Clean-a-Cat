--!strict
-- showerGlide: (issue 2599, Derek 2026-12-09: "the water gun that shoots for the minigame moves a little too
-- weird/agressively fast when moving it around") the shower glides after the finger at 12 a second instead of 30 and
-- is aimed off a normal leaned most of the way toward the camera, so it slides round the cat instead of snapping
-- (Spa/ToolOnCat). Client only; with showerAim.
return { default = "off" }
