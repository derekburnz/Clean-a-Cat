--!strict
-- JarRules: what is left of the tip jar (issues 517, 1870; removed in issue 2311). Derek, mobile test 2026-12-08:
-- "remove the tips jar". The jar is gone from the game, but a save may still hold coins that were waiting in it
-- (save.jarCoins, what the helpers left while away, and save.jarTips, the hand washes' tips). JarService pays them
-- once, on load, and empties both fields, so nobody loses a coin. Pure, so tests/specs/JarRules.spec.luau covers it.
--
-- The payout is what a tap on the jar would have paid that moment: everything in it, and the full jar's bonus when
-- FILL_CATS tips were in (JarRules.payout before issue 2311), so a player who filled the jar is not paid less now.

local JarRules = {}

JarRules.FILL_CATS = 5 -- tips that made the jar full
JarRules.FULL_BONUS = 2 -- a full jar paid its tips three times
JarRules.FULL_FLOOR = 30 -- coins: the least a full jar paid
JarRules.MOST = 1000000 -- coins: a guard on a broken save, far over any jar's cap

-- A save value as whole coins: 0 for anything that is not a positive finite number, never over MOST.
local function whole(raw: unknown): number
	if type(raw) ~= "number" or raw ~= raw or raw <= 0 then
		return 0
	end
	return math.floor(math.min(raw, JarRules.MOST))
end

-- The coins a save's jar holds, paid once on load: `jarCoins` (the helpers' part) plus `jarTips` ({ count, coins },
-- nil when empty), with the full jar's bonus on the tips when FILL_CATS of them are in. 0 for an empty jar.
function JarRules.leftover(jarCoins: unknown, jarTips: unknown): number
	local held = whole(jarCoins)
	local count, tips = 0, 0
	if type(jarTips) == "table" then
		local data = jarTips :: { [any]: unknown }
		count = whole(data.count)
		tips = whole(data.coins)
	end
	if count >= JarRules.FILL_CATS and tips > 0 then
		tips = math.max(tips + math.floor(tips * JarRules.FULL_BONUS), JarRules.FULL_FLOOR)
	end
	return math.min(held + tips, JarRules.MOST)
end

return table.freeze(JarRules)
