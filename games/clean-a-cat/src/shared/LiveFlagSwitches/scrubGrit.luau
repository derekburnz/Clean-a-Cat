--!strict
-- scrubGrit (issue 2600, Derek 2026-12-09: "don't make the dirt instantly clear so easily it kinda ruins the part of
-- clearing it off being the game"): each mud patch takes ScrubRules.GRIT_RUB times the rubbing (about three passes,
-- fading with each) and the rest of the mud pops off only at ScrubRules.GRIT_REVEAL cleared. Read by
-- client/Controllers/ScrubController through ScrubRules.grit and ScrubController.revealShare. Go-live:
-- docs/growth/go-live/scrubGrit.md.
return { default = "off" }
