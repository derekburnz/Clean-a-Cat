--!strict
-- trailShort (issue 4627, Derek 2026-12-25: "Sometimes the arrow chooses the weirdest pathing"): in the walk-in spa the
-- floor arrow takes the short way. The back door and the Cat Hotel behind it are reached from the wash floor straight,
-- no longer out through the front door and back, and the bend round the counter follows the counter's real open end,
-- which moves as places are bought. Needs trailRound. Read by Spa/FloorTrail (TrailRules.shortWay). Client only: no
-- remote, nothing saved. Off: TrailRules.route, as before. Go-live line: docs/growth/go-live/trailShort.md.
return { default = "off" }
