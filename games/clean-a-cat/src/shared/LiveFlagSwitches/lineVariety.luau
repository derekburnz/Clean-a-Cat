--!strict
-- lineVariety (issue 3036, Derek 2026-12-13: "can see like 4 of the same customer in the shot fix that"): a new
-- customer at the door wears a townsfolk look nobody in the line wears, nor the last few customers served or taken
-- (they still wait in the spa as owners). Read by server/Util/LineLooks (pick) through FigureService.showQueue. No
-- remote, nothing saved; off, looks go in turn as before. Go-live line: docs/growth/go-live/lineVariety.md.
return { default = "off" }
