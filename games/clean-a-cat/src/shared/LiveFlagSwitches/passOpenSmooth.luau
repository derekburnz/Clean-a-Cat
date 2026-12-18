--!strict
-- passOpenSmooth (issue 3520; Derek 2026-12-17: "cat pass a little laggy on first open"): every CatPass draw used to
-- destroy and build all of the track's reward columns (30 levels, about 900 instances) in one frame, and a first
-- open draws more than once (on show, then the fill passes). With it on, a draw lays out every column's empty place,
-- fills the columns in view in that frame and the rest a few a frame after, nearest first; a newer draw stops an
-- older one's batches. Read by UI/CatPassWindow. Never changes what is shown once drawn.
return { default = "off" }
