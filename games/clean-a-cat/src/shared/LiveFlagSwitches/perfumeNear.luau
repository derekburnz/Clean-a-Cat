--!strict
-- perfumeNear (issue 3328; Derek on dev, 2026-12-16: "the perfume step doesn't even have it pointed properly or follow
-- mouse properly and make it so you need to click relatively close to the cat at least"): the perfume bottle stands
-- upright with its nozzle at the spot under the pointer, follows the mouse or the held finger everywhere on the
-- screen in one pose, and a press sprays only on the cat or within PerfumeNearRules.NEAR of his size from his middle.
-- Client only. Read by Spa/ToolOnCat and Controllers/ScrubController (Shared.PerfumeNearRules).
return { default = "off" }
