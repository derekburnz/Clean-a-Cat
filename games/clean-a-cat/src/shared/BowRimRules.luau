--!strict
-- BowRimRules (switch bowRim, issue 3499; Derek on dev, 2026-12-17: "bow is still missing the outline highlight so its
-- easier to find"). bowShow's outline on the table bow is a Highlight, and on Derek's device it does not draw
-- (Highlights are capped at 31 a client and may not draw on some devices or graphics levels; ClawGlow avoids them for
-- the same reason). With the switch on each bow on the table gets a rim with no Highlight: a plain yellow copy of the
-- bow's own shape, SCALE times its size, centred on the bow and pushed just behind it from the camera, so the bow
-- covers its middle and only a yellow edge round the bow shows. It pulses gently and is gone while the bow is in the
-- hand. Pure numbers; Spa/BowTable draws it, and a spec covers them.
local BowRimRules = {}

BowRimRules.FLAG = "bowRim"
BowRimRules.SCALE = 1.35 -- the rim's size in bow sizes: about 7 px of edge each side of a 40 px bow on a phone
BowRimRules.COLOR = Color3.fromRGB(255, 214, 51) -- the bow step's yellow (Spa/BowTable, Spa/BowGuide)
BowRimRules.PERIOD = 1 -- seconds a pulse takes, like bowShow: far under three flashes a second
BowRimRules.SOLID = 0 -- the rim's Transparency at the pulse's strongest
BowRimRules.SOFT = 0.3 -- and at its softest

-- (switch bowPoint, issue 3736; Derek on dev, 2026-12-21: "bow outline highlight still not there for bow minigame maybe
-- also make it more obvious with a slight arrow on top"). A Studio check on main e6fcb18 with dev's switches found the
-- rim made but mostly hidden: it stood loose under Workspace, so WashScreenController took it for clutter and hid every
-- part of it more than its KEEP 4.5 studs from the tub, and the table puts the bow right on that line (4.2 to 4.7
-- studs), so only a yellow blob on the bow's left showed. With the switch on the rim lives in the bow's own button
-- (inside the wash's folder, which the wash screen never hides) and is marked as the wash's own, it is POINT_SCALE
-- times the bow (about 12 px of edge on a phone, not 7), and the arrow over the bow is POINT_ARROW_PX tall and stands
-- POINT_LIFT studs higher, clear of the show-how finger's ring on the bow.
BowRimRules.POINT_FLAG = "bowPoint"
BowRimRules.POINT_SCALE = 1.6
BowRimRules.POINT_ARROW_PX = 46
BowRimRules.POINT_LIFT = 0.35

-- The rim's size in bow sizes, with bowPoint `point` on or off.
function BowRimRules.scale(point: boolean): number
	return if point then BowRimRules.POINT_SCALE else BowRimRules.SCALE
end

-- Studs to push the rim back from the camera so the bow's front stays in front of it: the depth the rim grew on one
-- side, plus a hair. `extent` is the bow's largest side in studs. Never negative, never NaN.
function BowRimRules.push(extent: number, scale: number?): number
	if extent ~= extent or extent <= 0 or extent == math.huge then
		return 0
	end
	return extent * ((scale or BowRimRules.SCALE) - 1) / 2 + 0.02
end

-- The rim's Transparency `t` seconds in: 1 (gone) while the bow is `held`, else a slow pulse from SOLID to SOFT;
-- `still` (Reduced Motion) holds it at SOLID.
function BowRimRules.look(t: number, held: boolean, still: boolean): number
	if held then
		return 1
	end
	if still or t ~= t or math.abs(t) == math.huge then
		return BowRimRules.SOLID
	end
	local wave = 0.5 - 0.5 * math.cos(t / BowRimRules.PERIOD * 2 * math.pi)
	return BowRimRules.SOLID + (BowRimRules.SOFT - BowRimRules.SOLID) * wave
end

return table.freeze(BowRimRules)
