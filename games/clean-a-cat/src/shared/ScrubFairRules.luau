--!strict
-- ScrubFairRules (switch scrubFair, issue 3145; Derek 2026-12-15: "the fun part of the game is meant to be the most
-- polished frictionless experience", and 2026-12-09: mud "must take real scrubbing, never clear instantly"). The
-- Studio timing run (PR 3142) took about 12 s of steady rubbing for a level 1 cat and about 2 minutes at a child's
-- pace. The effort stays, but every honest rub counts:
--   * reach: the starter sponge reaches REACH times as far (a child's circles land near the mud, not on it); a better
--     sponge keeps its own reach when that is bigger
--   * grit: a patch takes GRIT times its pace's rubbing (scrubGrit's 1.75 before), never under ONE_SWIPE sweeps of
--     the sponge's whole reach (and never more than before), so one swipe over a patch never clears it. The spec's
--     replay: a steady rub of a level 1 cat 12 s before, about 7.3 s with the switch; a child's slow wobbly one
--     about 41 s before, about 19 s with it (26 s without the longer reach)
--   * reveal: the rest pops off at REVEAL cleared (scrubGrit's 0.95 before), the bar's own full mark
--   * the turn: rubbing while the cat turns in the tub was dropped; it is kept (at most BANK_MAX studs) and counted
--     on the first rub after the turn
-- Pure, so tests/specs/ScrubFairRules.spec.luau covers it, with a replay of a steady and a child's slow wobbly rub.
--
--   ScrubFairRules.reach(radius, on) -> number                     the sponge's reach
--   ScrubFairRules.toClear(pace, grit, reach, on) -> number        studs of rubbing a patch needs
--   ScrubFairRules.reveal(on, grit) -> number?                     share cleared when the rest pops off
--   ScrubFairRules.bank(held, travel) -> number                    rubbing kept while the cat turns
local ScrubRules = require(script.Parent:WaitForChild("ScrubRules"))

local ScrubFairRules = {}

ScrubFairRules.FLAG = "scrubFair"
ScrubFairRules.REACH = 1.15 -- the starter sponge's 0.9 studs becomes about 1.04
ScrubFairRules.GRIT = 1.0 -- a starter's patch: 2.6 studs, was 4.55; with Bubble Soap 2.28 (the ONE_SWIPE floor), was 3.5
ScrubFairRules.ONE_SWIPE = 1.1 -- a patch needs at least this many sweeps across the sponge's whole reach
ScrubFairRules.REVEAL = 0.9
ScrubFairRules.BANK_MAX = ScrubRules.MAX_RUB_PER_STEP

local function good(n: number): boolean
	return n == n and n > 0 and n < math.huge
end

function ScrubFairRules.reach(radius: number, on: boolean): number
	if not on or not good(radius) then
		return radius
	end
	return math.max(radius, ScrubRules.SPONGE_RADIUS * ScrubFairRules.REACH)
end

-- `pace` is the pace's rubToClear (WashPace), `grit` whether scrubGrit is on, `reach` the sponge's reach now.
function ScrubFairRules.toClear(pace: number, grit: boolean, reach: number, on: boolean): number
	if not on then
		return ScrubRules.grit(pace, grit)
	end
	local need = if grit then pace * ScrubFairRules.GRIT else pace
	if good(reach) then
		-- never more than the rubbing it took before the switch, so a better sponge is never slower with it
		need = math.max(
			need,
			math.min(ScrubFairRules.ONE_SWIPE * 2 * reach, ScrubRules.grit(pace, grit))
		)
	end
	return need
end

function ScrubFairRules.reveal(on: boolean, grit: boolean): number?
	if on then
		return ScrubFairRules.REVEAL
	end
	return if grit then ScrubRules.GRIT_REVEAL else nil
end

function ScrubFairRules.bank(held: number, travel: number): number
	local kept = if held == held and held > 0 then held else 0
	if travel == travel and travel > 0 then
		kept += math.min(travel, ScrubRules.MAX_RUB_PER_STEP)
	end
	return math.min(kept, ScrubFairRules.BANK_MAX)
end

return table.freeze(ScrubFairRules)
