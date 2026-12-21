--!strict
-- ClaimCoinsRules (switch claimCoins, issue 3770; Derek 2026-12-21: "have a satisfying 'claim" click instead with
-- sound/vfx of money going into balance after claim is clciekd"). The server pays a wash's coins when the wash ends
-- (SpaService), before the recap card shows, so the coin pill already held them and Claim! only closed the card.
-- With the switch on, from the moment the wash's recap is on its way the pill keeps the number from before the wash;
-- Claim! clicks with the reward chime and a gold flash at the card's total, then a handful of gold coins arc from the card's total into the pill, and as the first lands the
-- pill bumps and counts up to the real balance (Effects/CoinBump, with its coinPop). Any other close (the X, a pick,
-- the switch going off) lets the pill count up at once with no flight. Look only: no remote, no save field.
-- Pure, so tests/specs/ClaimCoinsRules.spec.luau covers it; Effects/ClaimCoins plays it.
local ClaimCoinsRules = {}

ClaimCoinsRules.FLAG = "claimCoins"
-- the switches it stands on: Claim! itself (recapClaim) and the pill's count-up (coinBump)
ClaimCoinsRules.NEEDS = { "recapClaim", "coinBump" }

ClaimCoinsRules.FEWEST = 5 -- coins in the flight for the smallest total
ClaimCoinsRules.MOST = 12 -- and the biggest
ClaimCoinsRules.GAP = 0.045 -- seconds between one coin's take-off and the next
ClaimCoinsRules.FLIGHT = 0.55 -- seconds one coin takes from the total to the pill
ClaimCoinsRules.LEAD = 0.08 -- seconds from the tap until the first coin leaves (the flash at the total)
ClaimCoinsRules.SAFETY = 4 -- seconds past its print wait a recap on its way may take to show before the pill lets go
ClaimCoinsRules.LIFT = 0.35 -- the arc's rise, as a share of the distance flown
ClaimCoinsRules.SPREAD = 26 -- design px the coins scatter from the total's middle as they take off
ClaimCoinsRules.SIZE = 34 -- design px of one coin

function ClaimCoinsRules.on(isOn: (name: string) -> boolean): boolean
	if not isOn(ClaimCoinsRules.FLAG) then
		return false
	end
	for _, name in ClaimCoinsRules.NEEDS do
		if not isOn(name) then
			return false
		end
	end
	return true
end

-- What the pill shows while the card is open: the balance less the card's total, never below 0 or above the balance.
function ClaimCoinsRules.held(balance: number, total: number): number
	if balance ~= balance or total ~= total then
		return math.max(0, balance)
	end
	return math.clamp(balance - math.max(0, total), 0, math.max(0, balance))
end

-- How many coins fly for a card's total: more coins for a bigger total, FEWEST to MOST.
function ClaimCoinsRules.count(total: number): number
	if total ~= total or total <= 0 then
		return 0
	end
	local n = ClaimCoinsRules.FEWEST + math.floor(math.log10(math.max(1, total)) * 2)
	return math.clamp(n, ClaimCoinsRules.FEWEST, ClaimCoinsRules.MOST)
end

-- Seconds from the tap until the last coin lands.
function ClaimCoinsRules.length(count: number): number
	if count <= 0 then
		return 0
	end
	return ClaimCoinsRules.LEAD + (count - 1) * ClaimCoinsRules.GAP + ClaimCoinsRules.FLIGHT
end

-- Coin `i` (1 based) `t` seconds after the tap: how far along its flight it is, 0 before take-off and 1 landed.
-- Eased in, so a coin leaves softly and speeds into the pill.
function ClaimCoinsRules.along(t: number, i: number): number
	local u = (t - ClaimCoinsRules.LEAD - (i - 1) * ClaimCoinsRules.GAP) / ClaimCoinsRules.FLIGHT
	local k = math.clamp(u, 0, 1)
	return k * k * (3 - 2 * k) * 0.4 + k * k * 0.6
end

-- Where a coin is at `k` (0 to 1) of its flight from `from` to `to` (real px), on an arc that rises LIFT of the
-- distance above the straight line, starting `scatter` px off the total's middle.
function ClaimCoinsRules.spot(from: Vector2, to: Vector2, scatter: Vector2, k: number): Vector2
	local start = from + scatter
	local distance = (to - start).Magnitude
	local mid = (start + to) / 2 - Vector2.new(0, distance * ClaimCoinsRules.LIFT)
	local a = start:Lerp(mid, k)
	local b = mid:Lerp(to, k)
	return a:Lerp(b, k)
end

-- The scatter of coin `i` of `count`: points round a small circle, the same every time, `size` px across.
function ClaimCoinsRules.scatter(i: number, count: number, size: number): Vector2
	if count <= 0 then
		return Vector2.zero
	end
	local turn = (i - 1) / count * math.pi * 2 + 0.6
	local ring = if i % 2 == 0 then 1 else 0.55
	return Vector2.new(math.cos(turn), math.sin(turn)) * size * ring
end

-- The coin's size at `k` of its flight: pops up to 1.15 as it leaves and shrinks to 0.7 into the pill.
function ClaimCoinsRules.scale(k: number): number
	if k <= 0 then
		return 0
	elseif k < 0.15 then
		return 1.15 * (k / 0.15)
	end
	return 1.15 - 0.45 * ((k - 0.15) / 0.85)
end

return table.freeze(ClaimCoinsRules)
