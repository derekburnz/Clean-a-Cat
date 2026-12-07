--!strict
-- JarRules: the tip jar that fills while the player is away (issue 517; tuning section 13 and build.Garden.effect).
-- Each hired worker puts RATE coins an hour in the jar while the player is away, for at most the jar's hours of fill
-- (8, or 12 with the Garden, which also fills it 1.25 times as fast). Coins wait in the jar (save.jarCoins) until
-- the player taps it. The time it last filled from is save.jarAt (os.time(), the server's clock). Online time
-- never fills it: the workers pay straight away then. Pure, so tests/specs/JarRules.spec.luau covers it; JarService
-- runs it. Behind the LiveFlags switch tipJar.

local JarRules = {}

JarRules.FLAG = "tipJar"
JarRules.ATTRIBUTE = "JarCoins" -- Player attribute: the coins waiting in the jar, for the jar's prompt
JarRules.RATE = 30 -- jar.rate: coins an hour per hired worker while away
JarRules.PROMPT_REACH = 10 -- studs; the jar's prompt shows within this distance
JarRules.SERVER_REACH = 16 -- studs; the server's distance check, with room for lag

-- The most the jar holds for `workers` hired workers, `hours` of fill at `times` the rate.
function JarRules.cap(workers: number, hours: number, times: number): number
	return math.floor(JarRules.RATE * times * workers * hours)
end

-- The jar after the player was away from `at` until `now`: its coins, never above the cap. A jar never stamped
-- (`at` 0), a clock that went back, or no workers adds nothing.
function JarRules.fill(
	coins: number,
	at: number,
	now: number,
	workers: number,
	hours: number,
	times: number
): number
	local held = if coins == coins and coins > 0 then math.floor(coins) else 0
	if at <= 0 or now <= at or workers <= 0 then
		return held
	end
	local away = math.min(now - at, hours * 3600)
	local added = math.floor(JarRules.RATE * times * workers * away / 3600)
	return math.min(held + added, math.max(held, JarRules.cap(workers, hours, times)))
end

-- (switch jarFill, issue 1870) Derek on dev, 2026-12-06: "remove the collect the tips pop up and players can just do
-- that whenever the jar is full with a little bar above it and a big bonus when collecting when full add one context
-- tutorial at start and then for future just make it shake with a little sparkle when full so people know its rdy to
-- be picked up (don't make it every cat just every couple like maybe 5 ish)".
--
-- With the switch on, each customer's cat the player washes by hand drops a tip in the jar (TIP_SHARE of that wash's
-- tip, on top of the wash's own pay), and the jar is full after FILL_CATS of them. A full jar takes no more. Only a
-- full jar can be collected: it pays its tips and FULL_BONUS of them again, never under FULL_FLOOR. What the helpers
-- left while the player was away (save.jarCoins) also makes the jar full, and is paid with it, with no bonus on that
-- part. The tips wait in save.jarTips ({ count, coins }; not in a new save). TIP_SHARE, FILL_CATS, FULL_BONUS and
-- FULL_FLOOR are Design's to tune.
JarRules.FILL_FLAG = "jarFill"
JarRules.FILL_CATS = 5
JarRules.TIP_SHARE = 0.5
JarRules.FULL_BONUS = 2 -- a full jar pays its tips three times (Design-Agent, 2026-12-06: the full jar must read big)
JarRules.FULL_FLOOR = 30 -- coins: the least a jar filled by FILL_CATS washes pays (five common cats)
JarRules.FILL_ATTRIBUTE = "JarFill" -- Player attribute: how full the jar is, 0 to 1; nil with the switch off
JarRules.TIP_MOST = 100000 -- coins one tip can be: a guard, far over any wash's tip

export type Tips = { count: number, coins: number }

-- The save's tips made safe: whole numbers, never under 0, the count never over FILL_CATS. A save with none is empty.
function JarRules.cleanTips(raw: unknown): Tips
	local count, coins = 0, 0
	if type(raw) == "table" then
		local data = raw :: { [any]: any }
		if type(data.count) == "number" and data.count == data.count then
			count = math.clamp(math.floor(data.count), 0, JarRules.FILL_CATS)
		end
		if type(data.coins) == "number" and data.coins == data.coins and data.coins > 0 then
			coins = math.floor(math.min(data.coins, JarRules.TIP_MOST * JarRules.FILL_CATS))
		end
	end
	return { count = count, coins = coins }
end

-- The coins a wash whose tip was `tip` drops in the jar: TIP_SHARE of it, at least 1 for any tip at all.
function JarRules.tipIn(tip: number): number
	if tip ~= tip or tip <= 0 then
		return 0
	end
	return math.max(1, math.floor(math.min(tip, JarRules.TIP_MOST) * JarRules.TIP_SHARE + 0.5))
end

-- The jar after one more hand wash whose tip was `tip`. A full jar takes no more, and a wash with no tip adds none.
function JarRules.addTip(tips: Tips, tip: number): Tips
	local coins = JarRules.tipIn(tip)
	if tips.count >= JarRules.FILL_CATS or coins <= 0 then
		return { count = tips.count, coins = tips.coins }
	end
	return { count = tips.count + 1, coins = tips.coins + coins }
end

-- How full the jar is, 0 to 1: the tips' share of FILL_CATS, or full while the helpers' `away` coins wait in it.
function JarRules.share(tips: Tips, away: number): number
	if away == away and away > 0 then
		return 1
	end
	return math.clamp(tips.count / JarRules.FILL_CATS, 0, 1)
end

-- The coins the "Collect the tip" finger may point at, from the Player attributes: any coins with the fill switch
-- off; with it on, only once the jar is full (`fill` is FILL_ATTRIBUTE's value). nil is nothing to collect.
function JarRules.ready(coins: unknown, fill: unknown, fillOn: boolean?): number?
	if type(coins) ~= "number" or coins ~= coins or coins <= 0 then
		return nil
	end
	if fillOn == true and not (type(fill) == "number" and fill >= 1) then
		return nil
	end
	return coins
end

function JarRules.full(tips: Tips, away: number): boolean
	return JarRules.share(tips, away) >= 1
end

-- What collecting pays: all the coins, and how many of them are the full jar's bonus. Nothing unless it is full.
-- The bonus is on the tips only, and only when FILL_CATS of them are in.
function JarRules.payout(tips: Tips, away: number): (number, number)
	if not JarRules.full(tips, away) then
		return 0, 0
	end
	local held = if away == away and away > 0 then math.floor(away) else 0
	local bonus = 0
	if tips.count >= JarRules.FILL_CATS then
		local pays =
			math.max(tips.coins + math.floor(tips.coins * JarRules.FULL_BONUS), JarRules.FULL_FLOOR)
		bonus = pays - tips.coins
	end
	return held + tips.coins + bonus, bonus
end

-- (issue 1921, Derek 2026-12-06: "the bar looks buggy / overflowing") The fill bar over the jar is a round ended bar
-- inside a round ended track. A fill narrower than the track is tall cannot be round inside it and pokes out of the
-- track's end, so a jar with anything in it shows at least `least` (the track's height over its width) and an empty
-- one shows no fill at all. Returns the fill's share of the track, 0 for none, never over 1.
function JarRules.barShare(share: unknown, least: number): number
	if type(share) ~= "number" or share ~= share or share <= 0 then
		return 0
	end
	local floor = if least == least then math.clamp(least, 0, 1) else 0
	return math.clamp(share, floor, 1)
end

-- (issue 1870, Sync-Agent on dev 2026-12-07: "the tip jar can't be tapped from the front because the counter blocks
-- the tap") The jar stands on the counter top, so from the lobby side the counter's own front and its lip are between
-- the camera and the jar and the tap's ray never reaches it. The tap's box keeps the jar's footprint and grows
-- upward by LIFT, into open air over the counter, where nothing can be in the way: a tap just over the jar still
-- reads as tapping the jar. Takes the box round the jar (its middle and size) and gives the tap box's middle and
-- size.
JarRules.TAP_LIFT = 2.2 -- studs the tap box rises over the jar: a counter lip is about 1.5 studs
function JarRules.tapBox(middle: Vector3, size: Vector3): (Vector3, Vector3)
	local lift = if JarRules.TAP_LIFT == JarRules.TAP_LIFT
		then math.max(JarRules.TAP_LIFT, 0)
		else 0
	local grown = Vector3.new(size.X, size.Y + lift, size.Z)
	return middle + Vector3.new(0, lift / 2, 0), grown
end

return table.freeze(JarRules)
