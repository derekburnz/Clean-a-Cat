--!strict
-- WashOwnRules: what a wash keeps with its cat, and what is read again as a cat goes into the tub (switch washOwn,
-- issue 4428). The server holds one cat record for the customer at the door. When the player takes another cat from
-- the counter the record gets the other cat's kind and order, but what a wash had already written on it stayed: after
-- a Give up (GiveUpRules) the next cat had the given up cat's clock, so a quick wash lost its stars.
--   The clock and the hidden mark are the cat's own. They wait on that cat's order while it sits on the counter, so
--   the same cat taken again goes on where it was (giving up is never a way to a better grade, issue 3363) and any
--   other cat starts fresh.
--   The soap and the brush are the player's: `strokes` and the soap are worked out each time a cat goes into the tub,
--   so a brush bought or a soap readied while the next cat already waits works on that cat.
-- Pure, so tests/specs/WashOwnRules.spec.luau covers it.
local SpaRules = require(script.Parent:WaitForChild("SpaRules"))
local ToolRules = require(script.Parent:WaitForChild("ToolRules"))
local WashPace = require(script.Parent:WaitForChild("WashPace"))

local WashOwnRules = {}

WashOwnRules.FLAG = "washOwn"

-- A started wash, as it waits on the order of a cat back on the counter.
export type Kept = {
	from: number, -- os.clock() when the cat first went into the tub (SpaRules.Cat.washFrom)
	mark: string?, -- the mark this wash hides (HiddenMarkRules)
}

-- What cat `cat` keeps when it goes back on the counter with hidden mark `mark`; nil when it was never in the tub.
function WashOwnRules.keep(cat: SpaRules.Cat, mark: string?): Kept?
	local from = cat.washFrom
	return if from ~= nil then { from = from, mark = mark } else nil
end

-- Another cat comes into the record `cat`: it goes on with its own started wash `kept`, or starts fresh (nil).
-- Returns its hidden mark.
function WashOwnRules.load(cat: SpaRules.Cat, kept: Kept?): string?
	cat.washFrom = if kept then kept.from else nil
	cat.washSeconds = nil
	cat.supply = nil
	cat.fluffedAt, cat.beat = nil, nil -- (perfumeBeat) the perfume is played again
	return if kept then kept.mark else nil
end

-- The strokes that brush `cat` as it goes into the tub now, with the tools owned now: the hand brush's or a better
-- one's (the kitten's always the hand brush's), the slow starter's and the shorter brushing on top.
function WashOwnRules.strokes(
	cat: SpaRules.Cat,
	owns: (id: string) -> boolean,
	isOn: (flag: string) -> boolean
): number
	local base = WashPace.pace(isOn).brushStrokes
	local strokes = if cat.mascot then base else ToolRules.brushStrokes(base, owns, isOn)
	local eased = cat.mascot == true or cat.tutorial == true
	return WashPace.quickStrokes(WashPace.slowStrokes(strokes, WashPace.slow(isOn, eased)), isOn)
end

return table.freeze(WashOwnRules)
