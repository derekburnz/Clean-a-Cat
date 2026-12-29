--!strict
-- ClaimAllRules: one Claim all wherever several rewards can wait at once (issue 2549, switch claimAll). Derek,
-- 2026-12-09: "Mixture for places where you can claim a lot of rewards, like playtime gifts, etc. Make claim alls."
-- The client sends one REMOTE with what to claim (one of KINDS); ClaimAllService asks that kind's service to pay every
-- reward that is ready on the save, each with the same checks as its single Claim, and sends one notice for all of
-- them (summary), which the reward pop shows big ("are yours"). The windows show Claim all, with a red count, only
-- when `least` rewards wait (offer): two, or one with claimAllOne on (issue 5173). The Quests window shows it from the
-- first with questClaimOne too (questOffer, issue 3910).
-- Places: Play gifts, Achievements, the Cat Index milestones, the CatPass (and its Christmas look). The Hotel's
-- Collect all already pays every room on the server; Quests pay by themselves; the Winter Bells presents are a choice each.
-- Pure, so tests/specs/ClaimAllRules.spec.luau covers it.
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))

local ClaimAllRules = {}

ClaimAllRules.FLAG = "claimAll"
ClaimAllRules.REMOTE = "RequestClaimAll"
ClaimAllRules.LABEL = "Claim all"
ClaimAllRules.DOT = Color3.fromHex("E83A3A") -- the red count on the button's corner, as the other "waits" dots
ClaimAllRules.MAX = 60 -- rewards one tap pays at most (the CatPass has 30 levels on two tracks)

ClaimAllRules.KINDS =
	table.freeze({ "playGifts", "achievements", "index", "catPass" }) :: { string }

-- `raw` as a kind when it is one of KINDS, else nil.
function ClaimAllRules.kind(raw: unknown): string?
	if type(raw) ~= "string" then
		return nil
	end
	return if table.find(ClaimAllRules.KINDS, raw) then raw else nil
end

-- How many things must wait before any Claim all or Open all shows. Derek, 2026-12-29: "have an open all button even if
-- there is only 1 reward to claim".
ClaimAllRules.ONE_FLAG = "claimAllOne"
function ClaimAllRules.least(isOn: (flag: string) -> boolean): number
	return if isOn(ClaimAllRules.ONE_FLAG) then 1 else 2
end

-- Whether a window shows Claim all: the switch on and enough rewards waiting.
function ClaimAllRules.offer(waiting: number, isOn: (flag: string) -> boolean): boolean
	return waiting >= ClaimAllRules.least(isOn) and isOn(ClaimAllRules.FLAG)
end

-- The Quests window's Claim all: also for a single waiting star with questClaimOne on. Derek, 2026-12-22: "even if
-- there is only 1 thing to claim in quests show the claim all button".
ClaimAllRules.QUEST_ONE_FLAG = "questClaimOne"
function ClaimAllRules.questOffer(waiting: number, isOn: (flag: string) -> boolean): boolean
	if waiting == 1 and isOn(ClaimAllRules.QUEST_ONE_FLAG) then
		return isOn(ClaimAllRules.FLAG)
	end
	return ClaimAllRules.offer(waiting, isOn)
end

-- `words` holds each reward's words once, `all` every one of them (claimWords)
export type Haul = { count: number, coins: number, words: { string }, all: { string } }

function ClaimAllRules.haul(): Haul
	return { count = 0, coins = 0, words = {}, all = {} }
end

-- One reward paid into `haul`: its coins are added up into one line, its other words kept once each in order.
function ClaimAllRules.add(haul: Haul, coins: number?, words: string?)
	haul.count += 1
	if coins and coins > 0 and coins == coins then
		haul.coins += math.floor(coins)
	end
	if words and words ~= "" then
		table.insert(haul.all, words)
		if not table.find(haul.words, words) then
			table.insert(haul.words, words)
		end
	end
end

-- (switch claimWords, issue 4466) Claim all said the same reward once however many came: six Royal Crates read "a
-- Royal Crate, 2 Royal Crates", and +10% rare cats twice read once. With the switch on the like ones are added up.
ClaimAllRules.WORDS_FLAG = "claimWords"

-- One reward's words as a number of a thing: "a Royal Crate" and "2 Royal Crates" are 1 and 2 of "Royal Crate",
-- "+10% tips" is 10 of "% tips". Nil when the words hold no number and name no crate (a title, a look).
local function read(words: string): (number?, string, string)
	local amount, rest = string.match(words, "^%+(%d+%.?%d*)(%%? .+)$")
	if amount and rest then
		return tonumber(amount), rest, "plus"
	end
	local count, name = string.match(words, "^(%d+) (.+)$")
	if count == nil then
		count, name = "1", string.match(words, "^an? (.+)$") or words
	end
	local crate = string.match(name :: string, "^(.*[Cc]rate)s?$")
	if crate then
		return tonumber(count), crate, "crate"
	elseif string.match(words, "^%d") then
		return tonumber(count), name :: string, "count"
	end
	return nil, words, "once"
end

-- Every reward's words in `all`, the like ones added up into one, in the order they first came.
function ClaimAllRules.merged(all: { string }): { string }
	type Line = { first: string, rest: string, how: string, sum: number, times: number }
	local lines: { Line } = {}
	local byKey: { [string]: Line } = {}
	for _, words in all do
		for _, piece in string.split((string.gsub(words, " %+ (%d)", ", %1")), ", ") do
			local amount, rest, how = read(piece)
			local key = `{how}:{string.lower(rest)}`
			local line = byKey[key]
			if line == nil then
				line = { first = piece, rest = rest, how = how, sum = 0, times = 0 }
				byKey[key] = line
				table.insert(lines, line)
			end
			line.sum += amount or 0
			line.times += 1
		end
	end
	local out: { string } = {}
	for _, line in lines do
		if line.times == 1 or line.how == "once" then
			table.insert(out, line.first)
		elseif line.how == "plus" then
			table.insert(out, `+{math.floor(line.sum * 10 + 0.5) / 10}{line.rest}`)
		elseif line.how == "crate" then
			table.insert(out, `{line.sum} {line.rest}s`)
		else
			table.insert(out, `{line.sum} {line.rest}`)
		end
	end
	return out
end

-- The one notice for a haul: "3 rewards are yours! 175 coins, 4 supplies, Bubble crate". Nil when nothing was paid.
-- `isOn` reads the switches (LiveFlags.isOn when nil).
function ClaimAllRules.summary(haul: Haul, isOn: ((flag: string) -> boolean)?): string?
	if haul.count <= 0 then
		return nil
	end
	local parts: { string } = {}
	if haul.coins > 0 then
		table.insert(parts, `{haul.coins} coins`)
	end
	local on = isOn or LiveFlags.isOn
	local list: { string } = haul.words
	if on(ClaimAllRules.WORDS_FLAG) then
		list = ClaimAllRules.merged(haul.all)
	end
	for _, words in list do
		table.insert(parts, words)
	end
	local title = if haul.count == 1
		then "1 reward is yours!"
		else `{haul.count} rewards are yours!`
	if #parts == 0 then
		return title
	end
	return `{title} {table.concat(parts, ", ")}`
end

return table.freeze(ClaimAllRules)
