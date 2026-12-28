--!strict
-- CrateLineRules: the first crate's line says which crate came and how many (switch crateLineRight, issue 4947). A
-- player with no pets redeemed a code for 3 Bubble Crates: the Shop said so, and over that answer came "You got a
-- crate!" with the Gift Crate they already held. The line was given the best crate held, not the one that came, and
-- its words named none. Now CrateController counts what rose, words the line from that, and keeps it until the Shop
-- (where a code's answer stands) is shut.
-- Pure, so tests/specs/CrateLineRules.spec.luau covers it; CrateController and UI/init read it.
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local CrateViewRules = require(script.Parent:WaitForChild("CrateViewRules"))

local CrateLineRules = {}

CrateLineRules.FLAG = "crateLineRight"

export type Counts = { [string]: number } -- crates by kind (CrateRules.KINDS)
export type Line = { text: string, kind: string } -- kind: the crate whose picture it shows

-- The kinds of which there are more in `now` than in `before`, each with how many more.
function CrateLineRules.risen(before: Counts, now: Counts): Counts
	local out: Counts = {}
	for _, kind in CrateRules.KINDS do
		local more = (now[kind] or 0) - (before[kind] or 0)
		if more > 0 then
			out[kind] = more
		end
	end
	return out
end

-- `waiting` and `came` together: two codes before the Shop is shut are told in one line.
function CrateLineRules.add(waiting: Counts, came: Counts): Counts
	local out = table.clone(waiting)
	for kind, count in came do
		out[kind] = (out[kind] or 0) + count
	end
	return out
end

-- The line for the crates that came, never more of a kind than the player still holds. Nil when none is left. Several
-- kinds are told as one number, with the best one's picture. `titleOf` names a kind, CrateViewRules.title unless given.
function CrateLineRules.line(
	came: Counts,
	held: Counts,
	titleOf: ((kind: string) -> string)?
): Line?
	local total, kinds = 0, 0
	local best: string? = nil
	for _, kind in CrateRules.KINDS do -- the better crates come later in the list
		local count = math.min(came[kind] or 0, held[kind] or 0)
		if count > 0 then
			total += count
			kinds += 1
			best = kind
		end
	end
	if best == nil then
		return nil
	end
	local name = if kinds == 1 then (titleOf or CrateViewRules.title)(best) else "crate"
	if name == "Crate" then
		name = "crate" -- a crate with no name of its own
	end
	return {
		text = if total == 1
			then `You got a {name}! Open it in Pets`
			else `You got {total} {name}s! Open them in Pets`,
		kind = best,
	}
end

-- Whether notice `text` is this line: an open crate window makes it needless, as it does ToastRules.FIRST_CRATE.
function CrateLineRules.isLine(text: string): boolean
	return string.match(text, "^You got .+! Open %a+ in Pets$") ~= nil
end

return table.freeze(CrateLineRules)
