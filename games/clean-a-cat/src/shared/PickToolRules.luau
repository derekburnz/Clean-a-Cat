--!strict
-- PickToolRules: at each hand step of a wash the player taps that step's tool to pick it up (switch pickTool, issue
-- 1752; Design-Agent's spec on the issue). Derek, 2026-12-04: "when switching between cleaning minigame points its not
-- obvious what your holding maybe with the table make them click to pickup proper equipment and then do the activity
-- that way they know what step it is".
--
-- The tools sit on the side table beside the tub (the bow table of issue 1720; they use its stands until the bows
-- do). The step's tool glows gold and bobs once, the others are dimmer, and nothing on the cat answers until the right
-- one is tapped. A tap on another tool wiggles it and the right one glows brighter: no fail, no lost star, no words.
-- After PAW_AFTER seconds a paw points at the right tool (from the start on Suds's wash); it never picks it. Where
-- the table's tools are off the screen or under MIN_TAP px, the same tools show as a row at the bottom of the screen.
-- The wash clock does not count the wait: the server takes each pick's wait off the hand work's seconds, at most
-- CREDIT_MAX a pick, so the pick never costs a star. Helpers never come here.
-- Pure, so tests/specs/PickToolRules.spec.luau covers it; Spa/PickTool and UI/HUD/ToolRow draw it, ScrubController
-- holds the step and SpaService keeps the clock.
local ShampooOnRules = require(script.Parent:WaitForChild("ShampooOnRules"))

local PickToolRules = {}

PickToolRules.FLAG = "pickTool"

-- The hand steps that take a tool, in the order a wash meets them, by the wash meter's names: a bar each, a tool each.
PickToolRules.STEPS = table.freeze({ "scrub", "brush", "lather", "rinse", "claws" }) :: { string }
-- Each step's picture (an Icons name; the wash meter's own), for the row at the bottom.
PickToolRules.ICON = table.freeze({
	scrub = "Sponge",
	brush = "Brush",
	lather = "Smell",
	rinse = "Wet",
	claws = "Claws",
}) :: { [string]: string }
-- (switch foamSplit, issue 2074) the lather is Foam up with the soap bar: its picture is the soap bar's
-- (WashDraft.FOAM_ICON, spelled out here so this module needs no other)
PickToolRules.SPLIT_FLAG = "foamSplit"
PickToolRules.FOAM_ICON = "SupplySoap"

-- A step's picture for the switch reader `isOn`, or nil for a name that is not a step. `shampoo`: (shampooOn, issue
-- 5159) Bubble Shampoo is on, so the lather's picture is its tub.
function PickToolRules.icon(
	step: string,
	isOn: (flag: string) -> boolean,
	shampoo: boolean?
): string?
	if step == "lather" and shampoo then
		return ShampooOnRules.ICON
	end
	if step == "lather" and isOn(PickToolRules.SPLIT_FLAG) then
		return PickToolRules.FOAM_ICON
	end
	return PickToolRules.ICON[step]
end

-- The hand step under way: `stage` is the visit's stage, `later` its later step ("smell" or "claws") and `rinsing`
-- whether the bath is at its rinse (the player's own, with the wash meter). `brushWaits` is true while the brush
-- stands behind later steps still to come (switch stepOrder: the cat is clean and its bath or claws come first).
-- Nil when no hand step runs.
function PickToolRules.step(
	stage: string?,
	later: string?,
	rinsing: boolean,
	brushWaits: boolean?
): string?
	if later == "claws" then
		return "claws"
	elseif later == "smell" then
		return if rinsing then "rinse" else "lather"
	elseif later ~= nil then
		return nil
	elseif stage == "dirty" then
		return "scrub"
	elseif stage == "clean" and brushWaits ~= true then
		return "brush"
	end
	return nil
end

-- The plan's mark that the brush comes after the later steps (switch stepOrder; LaterStepRules.BRUSH_LAST, spelled
-- out here so this module needs no other).
PickToolRules.BRUSH_LAST = "brushLast"

-- This wash's hand steps in order. `mud` is whether the cat has any mud to scrub, `plan` its later steps by their HUD
-- names ("bath", "claws"; anything else is skipped, but BRUSH_LAST puts the brush after them) and `rinse` whether the
-- bath ends in a rinse of the player's own.
function PickToolRules.steps(mud: boolean, plan: { string }, rinse: boolean): { string }
	local out: { string } = {}
	if mud then
		table.insert(out, "scrub")
	end
	local brushLast = table.find(plan, PickToolRules.BRUSH_LAST) ~= nil
	if not brushLast then
		table.insert(out, "brush")
	end
	for _, name in plan do
		if name == "bath" then
			table.insert(out, "lather")
			if rinse then
				table.insert(out, "rinse")
			end
		elseif name == "claws" then
			table.insert(out, "claws")
		end
	end
	if brushLast then
		table.insert(out, "brush")
	end
	return out
end

PickToolRules.SPOTS = 3 -- the table's stands

-- The tools on the table: at most SPOTS of this wash's, in order, `anchor` (the step now, or the last one) always
-- among them. Also where the anchor's tool is in that list (nil when the anchor is not one of the steps).
function PickToolRules.shown(steps: { string }, anchor: string?): ({ string }, number?)
	local at: number? = if anchor then table.find(steps, anchor) else nil
	local count = #steps
	local first = 1
	if count > PickToolRules.SPOTS then
		first = math.clamp((at or 1) - 1, 1, count - PickToolRules.SPOTS + 1)
	end
	local out: { string } = {}
	for index = first, math.min(first + PickToolRules.SPOTS - 1, count) do
		table.insert(out, steps[index])
	end
	return out, if at then at - first + 1 else nil
end

-- How a tool model sits on its stand: "front" for a tool that stands up (a shower head, a sprayer) shows its front to
-- the camera; any other lies with its top to the camera, as the sponge and the brush are seen on the fur.
function PickToolRules.face(model: string?): "front" | "top"
	if
		model and (string.find(model, "Shower", 1, true) or string.find(model, "Sprayer", 1, true))
	then
		return "front"
	end
	return "top"
end

PickToolRules.TOOL_SIZE = 1 -- studs: a tool's longest side on its stand (the stands are 1.25 apart)
PickToolRules.DIM = 0.5 -- how see-through the other tools are while one waits to be picked

-- The paw.
PickToolRules.PAW_AFTER = 4 -- seconds with no pick before the paw points at the right tool

-- Whether the paw points now: `waited` seconds into the wait, at once when `teach` (Suds's wash, the first step).
function PickToolRules.pawDue(waited: number, teach: boolean): boolean
	if waited ~= waited then
		return false
	end
	return teach or waited >= PickToolRules.PAW_AFTER
end

-- The right tool bobs once as its step starts: its lift `t` seconds in, 0 to 1 of BOB_HEIGHT. `still` (Reduced
-- Motion) keeps it down.
PickToolRules.BOB_SECONDS = 0.5
PickToolRules.BOB_HEIGHT = 0.25 -- studs
function PickToolRules.bob(t: number, still: boolean): number
	if still or t ~= t or t <= 0 or t >= PickToolRules.BOB_SECONDS then
		return 0
	end
	return math.sin(t / PickToolRules.BOB_SECONDS * math.pi)
end

-- A wrong tap: that tool's small side to side wiggle `t` seconds after the tap, -1 to 1 of WIGGLE_REACH, dying away.
-- `still` (Reduced Motion) gives none; the right tool's brighter glow is the answer then.
PickToolRules.WIGGLE_SECONDS = 0.4
PickToolRules.WIGGLE_TURNS = 3
PickToolRules.WIGGLE_REACH = 0.12 -- studs on the table; the row uses WIGGLE_PX
PickToolRules.WIGGLE_PX = 8 -- design px in the row
function PickToolRules.wiggle(t: number, still: boolean): number
	if still or t ~= t or t <= 0 or t >= PickToolRules.WIGGLE_SECONDS then
		return 0
	end
	local share = t / PickToolRules.WIGGLE_SECONDS
	return math.sin(share * PickToolRules.WIGGLE_TURNS * 2 * math.pi) * (1 - share)
end

-- The gold glow behind the right tool `t` seconds in: its size as a share of full (a slow pulse, as the bow table's
-- ring) and how see-through its fill is. `bright` after a wrong tap. `still` (Reduced Motion) holds the size.
PickToolRules.GLOW_PULSE = 1.1 -- seconds
PickToolRules.GLOW_SOFT = 0.7 -- the fill's transparency
PickToolRules.GLOW_BRIGHT = 0.35
function PickToolRules.glow(t: number, bright: boolean, still: boolean): (number, number)
	local fill = if bright then PickToolRules.GLOW_BRIGHT else PickToolRules.GLOW_SOFT
	if still or t ~= t then
		return 1, fill
	end
	return 0.9 + 0.1 * math.sin(t / PickToolRules.GLOW_PULSE * 2 * math.pi), fill
end

PickToolRules.POP_SECONDS = 0.2 -- the picked tool grows for a moment as it goes to the hand
PickToolRules.POP_SCALE = 1.25

-- Fit: is a tool on the table a fair target on this screen?
PickToolRules.MIN_TAP = 44 -- px, both ways (ui-review)
PickToolRules.TAP_WIDTH = 1.2 -- studs: a tool's tap box on its stand, as a bow's (BowTableRules)
PickToolRules.TAP_HEIGHT = 1.4
PickToolRules.TAP_MAX = 1.25 -- studs: the stands' pitch; a wider box would take its neighbour's taps
PickToolRules.EDGE = 8 -- px a tap box keeps from the screen's sides and bottom
PickToolRules.TOP_KEEP = 0.12 -- of the screen's height at the top, the step line's: a tool under it is not in view
PickToolRules.ROW_AFTER = 0.4 -- seconds the table must be out of (or back in) view before the row takes over (or goes)

-- The px one stud covers `depth` studs in front of a camera whose field of view is `fov` degrees top to bottom, on a
-- screen `height` px tall. 0 for anything not in front of it.
function PickToolRules.pxPerStud(depth: number, fov: number, height: number): number
	if depth ~= depth or fov ~= fov or height ~= height or depth <= 0 or fov <= 0 or fov >= 180 then
		return 0
	end
	return height / (2 * depth * math.tan(math.rad(fov) / 2))
end

-- A tool's tap box in studs, wide and high, so it is at least MIN_TAP px on a screen where a stud is `px` px: the
-- usual box, grown when that is too small. Nil when even the stands' pitch is under MIN_TAP: the table cannot be
-- tapped fairly there, and the row takes over.
function PickToolRules.tapSize(px: number): (number?, number?)
	if px ~= px or px <= 0 then
		return nil, nil
	end
	local need = PickToolRules.MIN_TAP / px
	if need > PickToolRules.TAP_MAX then
		return nil, nil
	end
	return math.max(PickToolRules.TAP_WIDTH, need), math.max(PickToolRules.TAP_HEIGHT, need)
end

-- Whether a tap box `wide` by `high` px centred on `at` is wholly in view on a screen `screen` px, clear of its edges
-- and of the step line's strip at the top.
function PickToolRules.inView(at: Vector2, wide: number, high: number, screen: Vector2): boolean
	if at.X ~= at.X or at.Y ~= at.Y then
		return false
	end
	local edge = PickToolRules.EDGE
	return at.X - wide / 2 >= edge
		and at.X + wide / 2 <= screen.X - edge
		and at.Y - high / 2 >= screen.Y * PickToolRules.TOP_KEEP
		and at.Y + high / 2 <= screen.Y - edge
end

-- The row at the bottom (UI/HUD/ToolRow): its pictures in order, which one is the step's, whether that one glows
-- brighter (a wrong tap), whether the paw points at it, and for a moment after the pick the one that was taken.
export type Row = {
	icons: { string },
	right: number,
	bright: boolean,
	paw: boolean,
	taken: number?,
}

-- One line that changes whenever the row would draw differently.
function PickToolRules.rowKey(row: Row?): string
	if row == nil then
		return ""
	end
	return `{table.concat(row.icons, ",")}|{row.right}|{row.bright}|{row.paw}|{row.taken or 0}`
end

-- The server's side: the seconds each pick waited come off the wash's hand work.
PickToolRules.CREDIT_MAX = 10 -- seconds one pick's wait can take off; a longer wait counts from there on
PickToolRules.MAX_PICKS = #PickToolRules.STEPS -- a wash has no more tools than this

export type Clock = {
	from: number?, -- when the wait that is open began
	credit: number, -- seconds of closed waits
	picks: number, -- waits closed by a pick
}

function PickToolRules.newClock(): Clock
	return { from = nil, credit = 0, picks = 0 }
end

-- A step's tool waits to be picked from `now`. A wait already open starts over (the player stepped out and back).
function PickToolRules.wait(clock: Clock, now: number)
	if now ~= now or clock.picks >= PickToolRules.MAX_PICKS then
		return
	end
	clock.from = now
end

-- The tool was picked at `now`: the open wait's seconds are kept, at most CREDIT_MAX. Returns them (0 with no wait
-- open, or once MAX_PICKS picks are counted).
function PickToolRules.pick(clock: Clock, now: number): number
	local from = clock.from
	clock.from = nil
	if from == nil or now ~= now or clock.picks >= PickToolRules.MAX_PICKS then
		return 0
	end
	local waited = math.clamp(now - from, 0, PickToolRules.CREDIT_MAX)
	clock.picks += 1
	clock.credit += waited
	return waited
end

-- Work on the cat was reported while a wait was open: that was no wait, and it earns nothing.
function PickToolRules.work(clock: Clock)
	clock.from = nil
end

-- The hand work's seconds with the waits taken off: `seconds` as the server measured them, less the clock's credit,
-- which is never more than CREDIT_MAX for each of the wash's `picks` tools. Never under 0.
function PickToolRules.seconds(seconds: number, clock: Clock?, picks: number): number
	if clock == nil or seconds ~= seconds or picks ~= picks then
		return seconds
	end
	local most = math.clamp(math.floor(picks), 0, PickToolRules.MAX_PICKS)
		* PickToolRules.CREDIT_MAX
	local credit = math.clamp(clock.credit, 0, most)
	if credit ~= credit then
		return seconds
	end
	return math.max(seconds - credit, 0)
end

return table.freeze(PickToolRules)
