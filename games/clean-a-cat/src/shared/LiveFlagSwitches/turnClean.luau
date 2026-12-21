--!strict
-- turnClean (issue 3788, Derek 2026-12-21: "cat not always turning even tho done all dirt on front side"): in the
-- scrub, four times a second, finger down or not, the cat turns to show mud left round the back once no mud the
-- player can reach is left on the side in view (ScrubRules.sideClean), one second after his last turn. Before, that
-- turn was tried only on a pointer move and dropped for good inside two seconds of the last turn. Read by
-- client/Controllers/ScrubController (cleanTurnTick). Go-live: docs/growth/go-live/turnClean.md.
return { default = "off" }
