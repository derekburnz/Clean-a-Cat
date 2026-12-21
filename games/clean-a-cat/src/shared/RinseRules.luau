--!strict
-- RinseRules: where the shower's water rinses foam (switch rinseLocal, issue 1879; the owner: "it should rinse off the
-- area its shooting at of foam not just slightly make entire cat foam go down then drop off all at once"). Under
-- rinseLocal only the puffs near the aim soak, the nearest most, and when the bar fills the foam left on the cat pops
-- one by one outward from where the water last hit instead of all at once. Pure, so tests/specs/RinseRules.spec.luau
-- covers it; ScrubController.rinseAt measures the distances and pops the puffs.
local RinseRules = {}

RinseRules.FLAG = "rinseLocal"
RinseRules.REACH = 0.6 -- share of the usual rinse reach that still gets wet
RinseRules.EDGE = 0.15 -- weight a puff right at the edge of the reach still gets, against 1 at the aim
RinseRules.STAGGER = 0.05 -- seconds between two leftover puffs popping at a full bar
-- (switch foamTidy, issue 2599) Derek on dev, 2026-12-09: "because their is more foam now adjust it so the minigame
-- takes a proper amount of time/cleaning each side and the water gun actually clears better". The foam coat
-- (foamCoat) covers the whole cat, but the puffs the rinse counts sit where the player rubbed, and REACH left the
-- spray about half a stud wide: water on plain foam often cleared nothing. With the switch the spray reaches
-- TIDY_REACH of the usual (still weighted to the aim), and a puff takes TIDY_SOAK seconds of spray to itself, so the
-- whole rinse is about 14 x 0.32 = 4.5 s of spraying, a little over 2 s on each side (the cat turns half way).
RinseRules.TIDY_FLAG = "foamTidy"
RinseRules.TIDY_REACH = 1.6
RinseRules.TIDY_SOAK = 0.32

-- The weight of a puff `dist` studs from the aim with a reach of `reach`: 1 at the aim, EDGE at the edge, 0 past it.
function RinseRules.weight(dist: number, reach: number): number
	if dist ~= dist or reach ~= reach or reach <= 0 or dist > reach then
		return 0
	end
	local t = math.clamp(dist / reach, 0, 1)
	return 1 - (1 - RinseRules.EDGE) * t
end

-- Each puff's share of one spray's water, from their distances to the aim: shares add up to 1 when any puff is in
-- reach (one shower's water, shared), all 0 when none is.
function RinseRules.shares(dists: { number }, reach: number): { number }
	local out = table.create(#dists, 0) :: { number }
	local sum = 0
	for i, dist in dists do
		local w = RinseRules.weight(dist, reach)
		out[i] = w
		sum += w
	end
	if sum <= 0 then
		return out
	end
	for i, w in out do
		out[i] = w / sum
	end
	return out
end

-- The order the leftover puffs pop in at a full bar: indices into `dists`, nearest to the aim first (ties keep their
-- order).
function RinseRules.order(dists: { number }): { number }
	local idx = table.create(#dists, 0) :: { number }
	for i in dists do
		idx[i] = i
	end
	table.sort(idx, function(a: number, b: number): boolean
		local da, db = dists[a], dists[b]
		if da == db then
			return a < b
		end
		return da < db
	end)
	return idx
end

-- The reach one spray really has, given every leftover puff's distance from the aim: the reach it was asked for, or
-- just far enough to take in the nearest puff when not one is in reach. A puff can sit where the aim never gets
-- close enough (under a belly, on a tail, on a cat bigger than usual), and then the rinse bar sticks one puff short
-- of full and the step never ends (Sync-Agent saw 92% on a special visitor, 2026-12-07). Widening only when nothing
-- at all is in reach leaves a rinse that works exactly as it was.
function RinseRules.reachFor(reach: number, dists: { number }): number
	if reach ~= reach or reach < 0 then
		return 0
	end
	local nearest = math.huge
	for _, dist in dists do
		if dist == dist and dist < nearest then
			nearest = dist
		end
	end
	if nearest == math.huge or nearest <= reach then
		return reach
	end
	return nearest
end

-- Seconds after the bar fills that the `rank`th leftover puff (1 first) pops.
function RinseRules.delay(rank: number): number
	return math.max(rank - 1, 0) * RinseRules.STAGGER
end

-- (switch rinseNow, issue 3305) A playtester on live, 2026-12-16: "Shower doesnt work right away". With foamCoat the
-- puffs are hidden and the coat washes off only as a whole puff pops, and under foamTidy one spray's water is shared
-- by every puff in the wide reach: seven puffs in reach gave the nearest under a quarter of it, so nothing washed off
-- and the bar stood at 0 for about 1.4 s of spraying. With the switch the puff nearest the aim takes at least FOCUS of
-- the water, the rinse's first puff takes FIRST_SOAK seconds, the very first spray soaks FIRST_SPRAY seconds (it
-- soaked nothing, having no spray before it to time from), and the bar counts the soaking too (RinseRules.fill). The
-- water is still one shower's, so the whole rinse takes about as long as before.
RinseRules.NOW_FLAG = "rinseNow"
RinseRules.FOCUS = 0.6
RinseRules.FIRST_SOAK = 0.1
RinseRules.FIRST_SPRAY = 0.06

-- `shares` (RinseRules.shares) with the biggest share raised to FOCUS and the others shrunk to fit, so they still add
-- up to what they did. Left alone when the biggest is FOCUS or more already, or nothing is in reach.
function RinseRules.focus(shares: { number }): { number }
	local out = table.clone(shares)
	local top, sum = 0, 0
	for i, share in out do
		if share ~= share or share < 0 then
			out[i] = 0
			continue
		end
		sum += share
		if top == 0 or share > out[top] then
			top = i
		end
	end
	if top == 0 or sum <= 0 or out[top] >= RinseRules.FOCUS * sum then
		return out
	end
	local rest = sum - out[top]
	local scale = if rest > 0 then (1 - RinseRules.FOCUS) * sum / rest else 0
	for i, share in out do
		out[i] = if i == top then RinseRules.FOCUS * sum else share * scale
	end
	return out
end

-- Seconds of spray a puff takes to pop: `need`, or FIRST_SOAK for the first puff of the rinse (`popped` is 0).
-- (switch rinseSnap, issue 3736; Derek on dev, 2026-12-21: "sometimes shooting water at foam is delayted before foam
-- falls off") With rinseNow only the rinse's first puff popped quickly; every later one needed TIDY_SOAK of water at
-- FOCUS of the spray, about half a second, so aiming at a fresh patch of foam showed nothing falling for that long.
-- With this switch the puff nearest the aim pops after SNAP_SOAK every time (ScrubController.rinseAt); the others
-- soak as before. Needs rinseNow.
RinseRules.SNAP_FLAG = "rinseSnap"
RinseRules.SNAP_SOAK = 0.1

function RinseRules.need(on: boolean, popped: number, need: number): number
	return if on and popped <= 0 then math.min(RinseRules.FIRST_SOAK, need) else need
end

-- The seconds one spray soaks: `soak`, or FIRST_SPRAY for a rinse's first spray (`first`), which had none.
function RinseRules.firstSpray(on: boolean, first: boolean, soak: number): number
	return if on and first then math.max(soak, RinseRules.FIRST_SPRAY) else soak
end

-- The rinse bar, 0 to 1: `popped` puffs gone of the `needed` a full bar takes, plus `wet`, the soaking of the puffs
-- still on (each one's share of its soak, added up), so the bar moves from the first frame of water. Just short of
-- full until the puffs themselves fill it. Off: `old`.
function RinseRules.fill(
	on: boolean,
	old: number,
	popped: number,
	wet: number,
	needed: number
): number
	if not on or popped ~= popped or wet ~= wet or needed ~= needed or needed <= 0 then
		return old
	end
	if popped >= needed then
		return 1
	end
	return math.max(old, math.min((popped + math.max(wet, 0)) / needed, 0.98))
end

return RinseRules
