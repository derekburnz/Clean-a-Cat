--!strict
-- CodeRules: codes typed in the store's Codes tab (issue 1769; Design-Agent's store-tabs spec), behind the switch codes,
-- off by default. Derek, 2026-12-04: "made it to claim codes you go through store".
--
-- The code list is never in the repo: it lives in the DataStore entry STORE / KEY, written by tools/opencloud/codes.sh,
-- as { [CODE] = { coins = n } | { crate = kind, count = n } | { supply = item, uses = n }, with ends = "YYYY-MM-DD" }.
-- CodeService reads it each READ_SECONDS. A code pays once a player (the save's codesUsed, at most USED_MAX kept), never
-- after its end day, and never anything Robux buys only. A wrong code and a used code get the same answer, NOT_A_CODE,
-- so codes cannot be found by trying, unless the switch codeWhy is on (issue 2772, Derek 2026-12-10: "put like code
-- invalid or code expired or code already used"): then the answer names why (WHY), since the codes are posted in the
-- game description anyway and the try limits below still stop guessing. Tries are limited: one each TRY_GAP seconds and TRIES_PER_MINUTE a minute.
-- Typed text is only compared on the server: it is never shown to anyone else or kept. Pure, so
-- tests/specs/CodeRules.spec.luau covers it.

local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local CrateViewRules = require(script.Parent:WaitForChild("CrateViewRules"))
local SupplyRules = require(script.Parent:WaitForChild("SupplyRules"))
local SupplyViewRules = require(script.Parent:WaitForChild("SupplyViewRules"))

local CodeRules = {}

CodeRules.FLAG = "codes"
CodeRules.STORE = "Codes_v1"
CodeRules.KEY = "codes"
CodeRules.REMOTE = "RedeemCode"
CodeRules.RESULT = "CodeResult"
CodeRules.READ_SECONDS = 300
CodeRules.MIN_LEN = 3
CodeRules.MAX_LEN = 20
CodeRules.USED_MAX = 100
CodeRules.TRY_GAP = 2
CodeRules.TRIES_PER_MINUTE = 10
CodeRules.MAX_COINS = 100000
CodeRules.MAX_COUNT = 10
CodeRules.NOT_A_CODE = "Not a code"
CodeRules.HINT = "Type a code"
CodeRules.WHY_FLAG = "codeWhy"
-- why a code paid nothing (switch codeWhy): a wrong code, an ended code, one this save used, or try again soon (too
-- fast, or nothing could be paid this time)
CodeRules.WHY = table.freeze({ "bad", "ended", "used", "wait" })

export type Reward = { coins: number?, crate: string?, supply: string?, count: number }
export type Code = { reward: Reward, ends: number } -- ends: the first second after its end day, Unix seconds
-- amount and name (codeRewards): what the code gave, "x3" and "Bubble Crate"; nil with the switch off or for a code that
-- is no longer in the list
export type Used = { code: string, icon: string, amount: string?, name: string? }
export type Shown = { icon: string, amount: string, name: string }

local DAY = 24 * 3600

-- What a player typed, as a code: capitals and digits only, MIN_LEN to MAX_LEN of them; nil for anything else.
function CodeRules.normalize(raw: unknown): string?
	if type(raw) ~= "string" or #raw > CodeRules.MAX_LEN * 4 then
		return nil
	end
	local code = string.upper((string.gsub(raw, "%s", "")))
	if
		not string.match(code, "^[A-Z0-9]+$")
		or #code < CodeRules.MIN_LEN
		or #code > CodeRules.MAX_LEN
	then
		return nil
	end
	return code
end

local function dayEnd(raw: unknown): number?
	if type(raw) ~= "string" then
		return nil
	end
	local y, m, d = string.match(raw, "^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
	if y == nil then
		return nil
	end
	local year, month, day = tonumber(y) :: number, tonumber(m) :: number, tonumber(d) :: number
	if month < 1 or month > 12 or day < 1 or day > 31 then
		return nil
	end
	local yy = if month <= 2 then year - 1 else year
	local era = math.floor(yy / 400)
	local yoe = yy - era * 400
	local mp = (month + 9) % 12
	local doy = math.floor((153 * mp + 2) / 5) + day - 1
	local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
	return (era * 146097 + doe - 719468 + 1) * DAY
end

local function whole(raw: unknown, max: number): number?
	if type(raw) ~= "number" or raw ~= raw or raw < 1 or raw > max then
		return nil
	end
	return math.floor(raw)
end

local function name(raw: unknown): string?
	return if type(raw) == "string"
			and string.match(raw, "^[A-Za-z][A-Za-z0-9]*$")
			and #raw <= 40
		then raw
		else nil
end

-- The code list from the DataStore's value; a code with no known reward or no end day is left out.
function CodeRules.cleanList(raw: unknown): { [string]: Code }
	local out: { [string]: Code } = {}
	if type(raw) ~= "table" then
		return out
	end
	for key, entry in raw :: { [any]: any } do
		local code = CodeRules.normalize(key)
		local ends = if type(entry) == "table" then dayEnd(entry.ends) else nil
		if code and ends and code == key then
			local coins = whole(entry.coins, CodeRules.MAX_COINS)
			local crate, supply = name(entry.crate), name(entry.supply)
			local reward: Reward = {
				coins = coins,
				crate = if coins then nil else crate,
				supply = if coins or crate then nil else supply,
				count = if supply and not (coins or crate)
					then whole(entry.count, 99) or 1
					else whole(entry.count, CodeRules.MAX_COUNT) or 1,
			}
			if coins or crate or supply then
				out[code] = { reward = reward, ends = ends }
			end
		end
	end
	return out
end

-- The save's used codes: capitals and digits only, the newest USED_MAX, no repeats.
function CodeRules.cleanUsed(raw: unknown): { string }
	local out: { string } = {}
	local seen: { [string]: boolean } = {}
	if type(raw) ~= "table" then
		return out
	end
	for _, entry in raw :: { any } do
		local code = CodeRules.normalize(entry)
		if code and not seen[code] then
			seen[code] = true
			table.insert(out, code)
		end
	end
	while #out > CodeRules.USED_MAX do
		table.remove(out, 1)
	end
	return out
end

-- The reward for `code` at `now`, or nil when it is not a code, has ended or was used: all three answer the same.
function CodeRules.check(
	list: { [string]: Code },
	used: { string },
	code: string?,
	now: number
): Reward?
	if code == nil then
		return nil
	end
	local found = list[code]
	if found == nil or now >= found.ends or table.find(used, code) ~= nil then
		return nil
	end
	return found.reward
end

-- Why `code` pays nothing at `now`: "used" when this save has used it, "ended" when it is a code past its end day,
-- else "bad". Only for an answer that paid nothing; the server alone decides it.
function CodeRules.why(
	list: { [string]: Code },
	used: { string },
	code: string?,
	now: number
): string
	if code == nil then
		return "bad"
	end
	if table.find(used, code) ~= nil then
		return "used"
	end
	local found: Code? = list[code]
	if found ~= nil and now >= found.ends then
		return "ended"
	end
	return "bad"
end

-- `used` without the codes that can no longer pay (ended, or gone from `list`), so USED_MAX only ever counts live
-- codes and an old one cannot come back by being pushed out. Only with a list read: an empty list keeps all.
function CodeRules.prune(used: { string }, list: { [string]: Code }, now: number): { string }
	if next(list) == nil then
		return used
	end
	local out: { string } = {}
	for _, code in used do
		local found = list[code]
		if found and now < found.ends then
			table.insert(out, code)
		end
	end
	return out
end

-- `used` with `code` added at the end, the oldest dropped past USED_MAX.
function CodeRules.remember(used: { string }, code: string): { string }
	local out = table.clone(used)
	table.insert(out, code)
	while #out > CodeRules.USED_MAX do
		table.remove(out, 1)
	end
	return out
end

-- The reward's picture, an Icons name.
function CodeRules.picture(reward: Reward): string
	if reward.coins then
		return "Coins"
	elseif reward.crate then
		return "Crate"
	end
	return "Gift"
end

-- (switch codeRewards, issue 4617; Derek 2026-12-25: "it just shows you got coins or crate. It doesn't say any details
-- on how much") What a reward shows.
CodeRules.REWARDS_FLAG = "codeRewards"

local function commas(n: number): string
	local out = tostring(math.floor(n))
	local changed = 1
	while changed > 0 do
		out, changed = string.gsub(out, "^(%d+)(%d%d%d)", "%1,%2")
	end
	return out
end

-- The reward's own picture (an Icons name), how many ("1,000" coins, "x3" of anything else) and its name.
function CodeRules.shown(reward: Reward, isOn: ((flag: string) -> boolean)?): Shown
	local coins, crate, supply = reward.coins, reward.crate, reward.supply
	if coins then
		return { icon = "Coins", amount = commas(coins), name = "Coins" }
	elseif crate then
		return {
			icon = CrateRules.icon(crate, isOn),
			amount = `x{reward.count}`,
			name = CrateViewRules.title(crate),
		}
	end
	local info = if supply then SupplyRules.INFO[supply] else nil
	return {
		icon = if supply then SupplyViewRules.PICTURES[supply] or "Gift" else "Gift",
		amount = `x{reward.count}`,
		name = if info then info.name else "Gift",
	}
end

-- What was paid, in words: "500 coins", "1 Bubble Crate", "3 Bubble Crates", "5 Speedy Soap". A supply past what a save
-- holds is paid in coins (SupplyRules.give): `added` uses went in and `coins` were paid for the rest.
function CodeRules.gotWords(reward: Reward, added: number?, coins: number?): string
	if reward.coins then
		return `{commas(reward.coins)} coins`
	end
	local name = CodeRules.shown(reward).name
	if reward.crate then
		return `{reward.count} {name}{if reward.count > 1 then "s" else ""}`
	end
	local uses, extra = added or reward.count, coins or 0
	if extra <= 0 then
		return `{uses} {name}`
	end
	return if uses > 0 then `{uses} {name} and {commas(extra)} coins` else `{commas(extra)} coins`
end

-- A try at `now` (os.clock seconds) after the earlier tries `tries` (their times): allowed or not, and the tries kept
-- (the last minute's only).
function CodeRules.canTry(tries: { number }, now: number): (boolean, { number })
	local kept: { number } = {}
	for _, at in tries do
		if now - at < 60 then
			table.insert(kept, at)
		end
	end
	local last = kept[#kept]
	if (last and now - last < CodeRules.TRY_GAP) or #kept >= CodeRules.TRIES_PER_MINUTE then
		return false, kept
	end
	table.insert(kept, now)
	return true, kept
end

return table.freeze(CodeRules)
