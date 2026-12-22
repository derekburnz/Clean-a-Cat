--!strict
-- ClaimAllRules: one Claim all wherever several rewards can wait at once (issue 2549, switch claimAll). Derek,
-- 2026-12-09: "Mixture for places where you can claim a lot of rewards, like playtime gifts, etc. Make claim alls."
-- The client sends one REMOTE with what to claim (one of KINDS); ClaimAllService asks that kind's service to pay every
-- reward that is ready on the save, each with the same checks as its single Claim, and sends one notice for all of
-- them (summary), which the reward pop shows big ("are yours"). The windows show Claim all, with a red count, only
-- when two or more rewards wait (offer); one waiting reward keeps its own Claim. The Quests window shows it from the
-- first (questOffer, issue 3910, switch questClaimOne).
-- Places: Play gifts, Achievements, the Cat Index milestones, the CatPass (and its Christmas look). The Hotel's
-- Collect all already pays every room on the server; Quests pay by themselves; the advent calendar has one door a day;
-- the Winter Bells presents are a choice each.
-- Pure, so tests/specs/ClaimAllRules.spec.luau covers it.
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

-- Whether a window shows Claim all: the switch on and two or more rewards waiting.
function ClaimAllRules.offer(waiting: number, isOn: (flag: string) -> boolean): boolean
	return waiting >= 2 and isOn(ClaimAllRules.FLAG)
end

-- The Quests window's Claim all: also for a single waiting star with questClaimOne on. Derek, 2026-12-22: "even if
-- there is only 1 thing to claim in quests show the claim all button".
ClaimAllRules.QUEST_ONE_FLAG = "questClaimOne"
function ClaimAllRules.questOffer(waiting: number, isOn: (flag: string) -> boolean): boolean
	if waiting == 1 then
		return isOn(ClaimAllRules.FLAG) and isOn(ClaimAllRules.QUEST_ONE_FLAG)
	end
	return ClaimAllRules.offer(waiting, isOn)
end

export type Haul = { count: number, coins: number, words: { string } }

function ClaimAllRules.haul(): Haul
	return { count = 0, coins = 0, words = {} }
end

-- One reward paid into `haul`: its coins are added up into one line, its other words kept once each in order.
function ClaimAllRules.add(haul: Haul, coins: number?, words: string?)
	haul.count += 1
	if coins and coins > 0 and coins == coins then
		haul.coins += math.floor(coins)
	end
	if words and words ~= "" and not table.find(haul.words, words) then
		table.insert(haul.words, words)
	end
end

-- The one notice for a haul: "3 rewards are yours! 175 coins, 4 supplies, Bubble crate". Nil when nothing was paid.
function ClaimAllRules.summary(haul: Haul): string?
	if haul.count <= 0 then
		return nil
	end
	local parts: { string } = {}
	if haul.coins > 0 then
		table.insert(parts, `{haul.coins} coins`)
	end
	for _, words in haul.words do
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
