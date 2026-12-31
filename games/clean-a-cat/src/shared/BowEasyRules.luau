--!strict
-- BowEasyRules (switch bowEasy, issue 5397; Derek, 2026-12-29: "worry more about fully fixing funnel drop offs").
-- With calmTips on, nothing said for 5 seconds where the bow goes or that the camera wants a tap, and a player who
-- only taps got nowhere at the bow: it had to be dragged. With this switch on, and with no yellow mark and no finger:
--   * the bow on its stand hops, and the see-through bow stays on the cat's head until the real one is on
--   * a tap on the bow puts it on, and so does a tap on the cat; the drag works as before
--   * the photo camera hops, and a tap on the cat takes the photo too
-- A tap on the cat counts from READY seconds after the bow or the camera showed, so the last rub of the step before
-- never does it. Client only: the server gets the same RequestPickBow and RequestPhoto. Pure; Spa/BowTable, BowGuide,
-- BowDrag, PhotoTap and ScrubController ask it.
local BowEasyRules = {}

BowEasyRules.FLAG = "bowEasy"
BowEasyRules.GHOST = 0.45 -- the see-through bow's transparency (0.65 without the switch)
BowEasyRules.READY = 1 -- seconds
BowEasyRules.STILL = math.rad(2) -- how far a press may drift, as an angle from the camera, and still be a tap
BowEasyRules.PERIOD = 1.5 -- seconds from one pair of hops to the next
BowEasyRules.HOPS = 0.7 -- of them, the seconds the two hops take
BowEasyRules.BOW_HOP = 0.22 -- studs
BowEasyRules.CAMERA_HOP = 0.35 -- studs

-- How high a hop is `t` seconds in, 0 to 1: two hops, the second half as high, then a rest. 0 for Reduced Motion.
function BowEasyRules.hop(t: number, still: boolean): number
	if still or t ~= t or math.abs(t) == math.huge then
		return 0
	end
	local at = t % BowEasyRules.PERIOD / BowEasyRules.HOPS * 2
	if at >= 2 then
		return 0
	end
	return math.sin(at % 1 * math.pi) * (if at < 1 then 1 else 0.5)
end

-- Was a press that drifted at most `drift` radians a tap?
function BowEasyRules.tapped(drift: number): boolean
	return drift <= BowEasyRules.STILL -- false for NaN
end

function BowEasyRules.ready(waited: number): boolean
	return waited >= BowEasyRules.READY
end

return table.freeze(BowEasyRules)
