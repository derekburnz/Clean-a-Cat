--!strict
-- BowTableRules: the bow step's bows on a little side table (switch bowTable, issue 1720). Derek, 2026-12-04: "add a
-- little table on the side of minigame scene with the bow on it so they can grab off that instead of it floating".
-- Model-Agent's CleanACat_Prop_BowTable (PR 1805) stands beside the tub with three small stands on it, each with an
-- Attachment BowSpot1 to BowSpot3, left to right as the player sees it. While the switch is on a bow shown for the
-- bow step sits on a stand at scale 1 (at BowDrag's 1.5 they overlap) and bowFront's floating spot is not used.
-- Pure, so tests/specs/BowTableRules.spec.luau covers it; Spa/BowTable does the placing.
local BowTableRules = {}

BowTableRules.FLAG = "bowTable"
BowTableRules.ASSET = "CleanACat_Prop_BowTable"
BowTableRules.NAME = "BowTable" -- the copy's name beside the bow buttons
-- In the tub's frame, as Model-Agent measured it from the wash camera: all three bows show on a 16:9 phone and a
-- 4:3 tablet, clear of the cat, the tub and the step line; the photo camera keeps the other side.
BowTableRules.OFFSET = Vector3.new(4.7, 0, 2.4)
BowTableRules.YAW = math.rad(40)
BowTableRules.SPOTS = 3
BowTableRules.BOW_SCALE = 1
-- The tap box round a bow on its stand, in studs: a bow is about 40 px across on a 667 by 375 phone there, so the
-- box is wider and taller than the bow (Model-Agent on the issue). The depth stays the button's own.
BowTableRules.TAP_WIDTH = 1.2
BowTableRules.TAP_HEIGHT = 1.4
BowTableRules.RING = 1.5 -- the yellow ring behind a bow, in bow widths across
BowTableRules.RING_PULSE = 1.1 -- seconds

-- The stand bow `index` of `count` shown sits on, 1 to SPOTS: one bow takes the middle stand, two the outer ones,
-- three one each. An index or a count out of range keeps the bow on a real stand.
function BowTableRules.spot(index: number, count: number): number
	local spots = BowTableRules.SPOTS
	if index ~= index or count ~= count then
		return math.ceil(spots / 2)
	end
	local shown = math.clamp(math.floor(count), 1, spots)
	local at = math.clamp(math.floor(index), 1, shown)
	if shown == 1 then
		return math.ceil(spots / 2)
	end
	if shown == 2 then
		return if at == 1 then 1 else spots
	end
	return at
end

function BowTableRules.spotName(index: number, count: number): string
	return `BowSpot{BowTableRules.spot(index, count)}`
end

-- The ring's size behind a bow `t` seconds in, as a share of its full size: a slow pulse between 0.8 and 1.
-- `still` (Reduced Motion) keeps it at 1.
function BowTableRules.pulse(t: number, still: boolean): number
	if still or t ~= t then
		return 1
	end
	return 0.9 + 0.1 * math.sin(t / BowTableRules.RING_PULSE * 2 * math.pi)
end

return table.freeze(BowTableRules)
