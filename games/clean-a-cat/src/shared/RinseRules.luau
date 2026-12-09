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

return RinseRules
