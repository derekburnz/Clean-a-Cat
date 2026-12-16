--!strict
-- ClawSnipRules: the claw step as taps (switch clawSnip, issue 1262). Derek, 2026-11-29: "the trimming claws minigame
-- needs fixing also it makes no sense". Design-Agent's spec on the issue: the camera moves in on the front paws, each
-- claw tip shows a pulsing yellow dot, a tap on a claw snips it at once (no holds), the meter fills one claw at a time,
-- the camera eases to the second paw, a miss wobbles the nearest dot, and the right trigger snips the claw nearest the
-- middle of the screen. Pure: ScrubController and Spa/WashView use it; specs cover it.
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))

local ClawSnipRules = {}

ClawSnipRules.FLAG = "clawSnip"
ClawSnipRules.TAP_RADIUS = 60 -- pixels from a paw's dot that still snip its next claw (Design: a generous 44 px target)
ClawSnipRules.HINT_AFTER = 4 -- seconds with no snip before the show-how hand taps the next claw
-- Sync on #1319: at 4.5 studs both front paws sat in one shot and the claws 7 to 8 px apart; about 2 frames one paw
-- Sync on #1319 (build 1710714): at 2.2 studs and aimed at the claw tips the close-up framed the tub water with the
-- legs cut off at the top, so it now stands a little further back and aims a little above the tips: the paw and the
-- lower leg fill the shot, not the water.
-- Sync's live tune on #1319 then found the claws under the water in every pair tried, so the water turns see-through
-- for the close-up (ScrubController) and the camera comes in close: Review-QA's pick, 1.6 and 0.6.
ClawSnipRules.CLOSE_DISTANCE = 1.6 -- studs from the paw to the camera in the close-up
ClawSnipRules.CLOSE_LIFT = 0.6 -- studs the close-up sits above the paw, so it looks down past the tub's rim
ClawSnipRules.CLOSE_AIM_UP = 0.4 -- studs above the claw tips the close-up looks at
ClawSnipRules.GLIDE = true -- the close-up eases in, between paws and out, even when the wash screen cuts its other moves

-- (switch clawClear, issue 1512) Derek on dev, 2026-12-02: "minigame for trimming claws because of the water makes it
-- hard to see the trimming claws and its not working that well". What was wrong: the water stayed 30 percent solid and
-- the white foam stayed whole, over claws that are near white and a few pixels wide; the yellow dot sat on top of the
-- claws it pointed at; and a tap counted only within TAP_RADIUS of the paw's middle, so on a big screen a click on an
-- outer claw (58 px out at 1080p, 78 at 1440p) was a miss, and a hit snipped the next claw in order, not the one
-- tapped. With the switch on: the tub's water, foam, bubbles and stream are hidden for the close-up, each long claw
-- glows through anything in front of it, a ring goes round the paw's claws in place of the dot, and a tap snips the
-- long claw nearest it when it lands in the ring or within TAP_RADIUS of that claw.
ClawSnipRules.CLEAR_FLAG = "clawClear"
ClawSnipRules.RING_MARGIN = 0.17 -- studs from a paw's outermost claw tip to its ring
ClawSnipRules.RING_LEAST = 0.5 -- studs across, the smallest ring (a paw with one claw)

-- Switch clawRingSmall (issue 1765, Derek 2026-12-04: "the circles are too big and its kinda just crowding"; Sync
-- measured the ring at 36% of the screen's height on a phone and on a desktop): a tighter ring, just round the claw
-- tips, a little over half as wide. A tap near a claw still lands outside it (TAP_RADIUS), so it is no harder.
ClawSnipRules.SMALL_FLAG = "clawRingSmall"
-- Switch clawOne (with clawClear; issue 1881, Derek 2026-12-06: "no need for the big yellow circle just highlight one
-- nail at a time and keep the rest no highlight"): the ring is not drawn and only the next claw to trim glows. Any
-- long claw can still be tapped.
ClawSnipRules.ONE_FLAG = "clawOne"
ClawSnipRules.SMALL_MARGIN = 0.04 -- studs from the outermost claw tip to the small ring
ClawSnipRules.SMALL_LEAST = 0.3 -- studs across, the smallest small ring

-- How wide the ring round a paw is, in studs, for claws whose tips reach `spread` studs from the paw's middle. It is
-- sized in the world, so it covers the same claws on a phone and on a big screen. `small` is clawRingSmall.
function ClawSnipRules.ringAcross(spread: number, small: boolean?): number
	local reach = if spread == spread then math.max(spread, 0) else 0
	if small then
		return math.max(ClawSnipRules.SMALL_LEAST, 2 * (reach + ClawSnipRules.SMALL_MARGIN))
	end
	return math.max(ClawSnipRules.RING_LEAST, 2 * (reach + ClawSnipRules.RING_MARGIN))
end

-- (clawClear) Does a tap land: it is `toClaw` pixels from the nearest long claw and `toCentre` pixels from the middle
-- of that claw's paw, whose ring is `ring` pixels in radius on this screen. Inside the ring always lands; outside it,
-- a tap within TAP_RADIUS of the claw still does, which is what keeps a small phone forgiving.
function ClawSnipRules.lands(toClaw: number, toCentre: number, ring: number): boolean
	if toClaw ~= toClaw or toCentre ~= toCentre or ring ~= ring then
		return false
	end
	return toClaw <= ClawSnipRules.TAP_RADIUS or toCentre <= ring
end

-- (switch clipWater, issue 2599) In the claw close-up the tub's water stays as a light tint instead of going (with
-- clawClear) or staying 70% see-through (without): this LocalTransparencyModifier, so the cat still sits in water but
-- the claws under it show.
ClawSnipRules.CLIP_WATER_FLAG = "clipWater"
ClawSnipRules.CLIP_WATER = 0.82

-- (switch blueWater, issue 2800; Derek on the store page video, 2026-12-10: "The water looks transparent for some of
-- the minigames but make sure its the good blue looking water for all minigames") however see-through a step asks
-- the water to be (the claw close-up 0.82, the scrub's low mud 0.7), it stays at most BLUE_WATER, so it still reads as
-- the blue tub water while what is under it shows through a little.
ClawSnipRules.BLUE_WATER_FLAG = "blueWater"
ClawSnipRules.BLUE_WATER = 0.4

-- The LocalTransparencyModifier the tub's water gets when a step wants it `wanted` see-through: as asked with the
-- blueWater switch off (`blue` false), at most BLUE_WATER with it on.
--
-- (switch clawWater, issue 3224; Derek on dev, 2026-12-15: "the minigame nail clipping can't really properly see
-- nails make the water more transparent") blueWater's cap left the claw close-up's water 60 percent solid blue over
-- claws that are near white and a few pixels wide. With the switch on, the close-up's own ask (CLIP_WATER, so it
-- needs clipWater) is not capped: the water there is CLAW_WATER see-through, a light blue tint the claws show
-- through. Every other ask (the scrub's low mud) keeps the blue cap. The switch is read here because
-- ScrubController calls this with the two arguments it always did.
ClawSnipRules.CLAW_WATER_FLAG = "clawWater"
ClawSnipRules.CLAW_WATER = 0.85

-- Pure: `clear` is the clawWater switch.
function ClawSnipRules.waterFor(wanted: number, blue: boolean, clear: boolean): number
	if clear and wanted >= ClawSnipRules.CLIP_WATER then
		return math.max(wanted, ClawSnipRules.CLAW_WATER)
	end
	if blue then
		return math.min(wanted, ClawSnipRules.BLUE_WATER)
	end
	return wanted
end

-- (switch clawPick, issue 3324; Derek on dev, 2026-12-16: "the nails still can't really be seen through water") the
-- close-up's own ask is PICK_WATER see-through at least, whatever the other water switches say: a faint tint, so the
-- paws and the tub's floor under the claws show too. Pure: `pick` is the clawPick switch.
ClawSnipRules.PICK_FLAG = "clawPick"
ClawSnipRules.PICK_WATER = 0.93

function ClawSnipRules.pickWater(wanted: number, usual: number, pick: boolean): number
	if pick and wanted >= ClawSnipRules.CLIP_WATER then
		return math.max(usual, ClawSnipRules.PICK_WATER)
	end
	return usual
end

function ClawSnipRules.waterSeeThrough(wanted: number, blue: boolean): number
	return ClawSnipRules.pickWater(
		wanted,
		ClawSnipRules.waterFor(wanted, blue, LiveFlags.isOn(ClawSnipRules.CLAW_WATER_FLAG)),
		LiveFlags.isOn(ClawSnipRules.PICK_FLAG)
	)
end

-- (clawClear) Is this tub part hidden for the close-up? `parent` is the name of the Model the part is in, `name` its
-- own: the tub's water, foam, bubbles and stream (Model-Agent's CleanACat_Station_Tub), and the effects Motion-FX adds
-- to the tub (TubLife's ripple, named CleanACat_Fx_...). The tub itself and the cat never are.
function ClawSnipRules.hidesForCloseUp(parent: string, name: string): boolean
	for _, ending in { "_Water", "_Foam", "_Bubbles", "_Stream" } do
		if string.sub(parent, -#ending) == ending then
			return true
		end
	end
	return string.sub(name, 1, 13) == "CleanACat_Fx_"
end

-- The index in `points` (screen points of the claws still long) nearest `at`, and how far it is; nil for none.
-- With `radius`, only a point within it counts.
function ClawSnipRules.nearest(points: { Vector2 }, at: Vector2, radius: number?): (number?, number)
	local best: number? = nil
	local bestDistance = math.huge
	for index, point in points do
		local distance = (point - at).Magnitude
		if distance < bestDistance and (radius == nil or distance <= radius) then
			best = index
			bestDistance = distance
		end
	end
	return best, bestDistance
end

-- Where the close-up camera stands for a paw at `target`, seen from the side the wide shot stands on (`from`, the
-- wide shot's position): CLOSE_DISTANCE along the floor toward `from` and CLOSE_LIFT above the paw. A `from` straight
-- above the paw looks from +Z.
function ClawSnipRules.closeEye(target: Vector3, from: Vector3): Vector3
	local flat = Vector3.new(from.X - target.X, 0, from.Z - target.Z)
	local dir = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.zAxis
	return target + dir * ClawSnipRules.CLOSE_DISTANCE + Vector3.yAxis * ClawSnipRules.CLOSE_LIFT
end

-- The point the close-up looks at for a paw whose claw tips centre on `target`: CLOSE_AIM_UP above them.
function ClawSnipRules.closeAim(target: Vector3): Vector3
	return target + Vector3.yAxis * ClawSnipRules.CLOSE_AIM_UP
end

-- Is the show-how hand due: the claw step has waited `idle` seconds since its start or the last snip?
function ClawSnipRules.hintDue(idle: number): boolean
	return idle == idle and idle >= ClawSnipRules.HINT_AFTER
end

-- (switch clipperSoft, issue 1732) Derek, 2026-12-04: "make the trimmer smaller it looks scary". Model-Agent's small
-- cream and sky trimmer (PR 1795) keeps the clipper's contract (Tip, Grip, the _JawTop and _JawBottom models), so the
-- hold and the snip work unchanged. The old clipper stays for rollback, and shows while the new model is not in the
-- game: `has(name)` says whether ReplicatedStorage.Assets holds a tool model.
ClawSnipRules.SOFT_FLAG = "clipperSoft"
ClawSnipRules.CLIPPER = "CleanACat_Tool_Clipper"
ClawSnipRules.CLIPPER_SOFT = "CleanACat_Tool_ClipperSoft"

function ClawSnipRules.clipper(
	isOn: (flag: string) -> boolean,
	has: (name: string) -> boolean
): string
	if isOn(ClawSnipRules.SOFT_FLAG) and has(ClawSnipRules.CLIPPER_SOFT) then
		return ClawSnipRules.CLIPPER_SOFT
	end
	return ClawSnipRules.CLIPPER
end

-- (issue 1935, Derek 2026-12-06: "the trimmer model just goes a little too far forward inside the cats foot just have
-- it be slightly closer to camera so its not inside eachothers models") The clipper is held by its Tip, and with the
-- Tip right on the claw its jaws stood inside the paw. It is held NEAR studs toward the camera from the claw's tip
-- instead: the same place on screen, in front of the paw on every cat size.
ClawSnipRules.NEAR = 0.45 -- studs toward the camera; a paw is about 0.5 deep on the biggest cat

-- Where the clipper's Tip is held for a claw tip at `tip`, seen from `eye`: NEAR studs toward the eye, and never
-- more than half the way to it (a camera right on the paw).
function ClawSnipRules.held(tip: Vector3, eye: Vector3): Vector3
	local to = eye - tip
	local far = to.Magnitude
	if far ~= far or far < 1e-3 then
		return tip
	end
	return tip + to.Unit * math.min(ClawSnipRules.NEAR, far / 2)
end

return table.freeze(ClawSnipRules)
