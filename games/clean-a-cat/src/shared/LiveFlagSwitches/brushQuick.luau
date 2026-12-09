--!strict
-- brushQuick: (issue 2599, Derek 2026-12-09: "the brush the fur minigame takes a little too long feels tedious") every
-- brushing takes 0.6 of its strokes, rounded up (8 becomes 5, a slow starter cat 10 becomes 6, the Pro Brush 6 becomes
-- 4); the server counts and cuts them once a cat and tells the client in CatReady (Shared/WashPace.quickStrokes,
-- Services/SpaService.sendCat). First session too (the kitten brushes 5).
return { default = "off" }
