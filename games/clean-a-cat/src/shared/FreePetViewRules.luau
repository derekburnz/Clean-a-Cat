--!strict
-- FreePetViewRules (issue 3599, switch freePetCard; Derek 2026-12-19: "the station/pet for it kind of sucks ... re-work
-- that area/menu"): what the free pet card shows, as two big gift cards side by side, each with its picture, its name
-- and its own button (his calls: reward pictures fill their card, the claim sits on the card it claims, a locked gift
-- says why with a picture).
--   gift 1  the group gift: the gift crate with the pets that can come out of it and their chances, plus the 150
--           coins while unpaid; Join (Roblox's join prompt, then the server checks the group) or Claim once joined
--   gift 2  the playtime gift (giftFlow stage 2): the good crate, its 30 minutes on a bar; locked until gift 1 is
--           taken, then a count of the minutes left, then Claim
-- Each turns to a green "Yours!" once taken; the ring and the card keep working after that (freePetOpen).
--
--   on(isOn)                  whether the card is drawn this way: the switch and everything it reads on
--   gifts(state, isOn)        the cards for GiftViewRules' state
--
-- Pure, so tests/specs/FreePetViewRules.spec.luau covers it; UI/FreePetCard draws it inside the Gift window.
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local FreeRewardRules = require(script.Parent:WaitForChild("FreeRewardRules"))
local GiftFlowRules = require(script.Parent:WaitForChild("GiftFlowRules"))
local GiftRules = require(script.Parent:WaitForChild("GiftRules"))
local GiftViewRules = require(script.Parent:WaitForChild("GiftViewRules"))
local GroupAskRules = require(script.Parent:WaitForChild("GroupAskRules"))
local GroupCratesRules = require(script.Parent:WaitForChild("GroupCratesRules"))
local TrueWordsRules = require(script.Parent:WaitForChild("TrueWordsRules"))

local FreePetViewRules = {}

FreePetViewRules.FLAG = "freePetCard"
-- (freePetSolo, issue 3765) one gift at a time, so the stand asks only for the group Join until it is done
FreePetViewRules.SOLO_FLAG = "freePetSolo"
-- What the card reads: the gift stand and its crate, the group check with Roblox's join prompt first (one button
-- does both), the stages and the playtime gift. With any of them off the card is the old one.
FreePetViewRules.NEEDS = table.freeze({
	GiftViewRules.FLAG,
	"pets",
	CrateRules.GIFT_FLAG,
	GiftRules.VERIFY_FLAG,
	GiftRules.JOIN_PROMPT_FLAG,
	GiftFlowRules.FLAG,
	FreeRewardRules.FLAG,
}) :: { string }

FreePetViewRules.TITLE = "Free pets"
FreePetViewRules.GIFT_LINE = "A free pet inside"
FreePetViewRules.EACH_LINE = "A free pet in each" -- (groupCrates) three crates
FreePetViewRules.COINS_LINE = "For joining the group"
FreePetViewRules.PLAY_LINE = `Play {FreeRewardRules.PLAY_SECONDS // 60} minutes`
FreePetViewRules.YOURS = "Yours!"
FreePetViewRules.AFTER = "After gift 1"
FreePetViewRules.JOIN_NOTE = `Join {GiftViewRules.GROUP_NAME}, it's free`
FreePetViewRules.NOT_YET_NOTE = "Not in the group yet"
FreePetViewRules.WAIT_NOTE = "One moment, then tap again"
FreePetViewRules.THANKS = "Thank you for playing!"

export type Odds = CrateRules.Odds -- a pet that can come out, with its chance
export type Action = {
	key: string, -- "claim": GiftCard's claim (the join prompt, then the server's check); "playClaim": the step's
	text: string,
	style: string, -- "join" (blue) or "claim" (green)
}

export type Gift = {
	key: string, -- "group" or "play"
	number: number, -- 1 or 2, on the picture's corner
	icon: string, -- the picture (UI/HUD/Icons)
	name: string,
	line: string, -- under the name: what it is, or the answer to the last Join or Claim press
	times: number?, -- (groupCrates) "x3" on the picture's corner: how many of it come
	boost: number?, -- (groupCrates with groupAsk) the minutes of 2x coins that come with it, on their own chip
	coins: number?, -- the coins chip on the picture, while they are still to come
	pets: { CrateRules.Odds }?, -- the pets that can come out, with their chances
	bar: { fill: number, text: string }?, -- the playtime bar: 0..1 and "12 / 30 min"
	locked: boolean, -- a lock on the picture, and the picture faded
	done: boolean, -- taken: a tick on the picture and "Yours!" in the button's place
	action: Action?, -- the button, or nil for the pill
	pill: string?, -- the words in the button's place when there is no button
	pillIcon: string?, -- the picture beside them: the gift crate (after gift 1), the clock, the tick
}

function FreePetViewRules.on(isOn: (string) -> boolean): boolean
	if not isOn(FreePetViewRules.FLAG) then
		return false
	end
	for _, key in FreePetViewRules.NEEDS do
		if not isOn(key) then
			return false
		end
	end
	return true
end

-- The stand's stage: 1 until the attribute comes (giftFlow is on whenever this card is).
local function stageOf(state: GiftViewRules.State): number
	return state.stage or 1
end

local function groupDone(state: GiftViewRules.State): boolean
	return stageOf(state) >= 2 or (state.claimed and state.coinsPaid == true)
end

local function groupGift(state: GiftViewRules.State, isOn: (string) -> boolean): Gift
	local done = groupDone(state)
	-- a save that took the gift crate before groupVerify (PR 1120): only the coins are left to give
	local coinsOnly = state.claimed and not done
	local count = if coinsOnly then 1 else GroupCratesRules.count(isOn)
	local boosts = count > 1 and not done and GroupAskRules.boosts(isOn)
	local action: Action? = nil
	local line = if coinsOnly
		then FreePetViewRules.COINS_LINE
		elseif count > 1 then FreePetViewRules.EACH_LINE
		else FreePetViewRules.GIFT_LINE
	if not done then
		local joined = GiftViewRules.joinedNow(state)
		action = {
			key = "claim",
			text = if joined then "Claim" else "Join",
			style = if joined then "claim" else "join",
		}
		if state.verify == "wait" then
			line = FreePetViewRules.WAIT_NOTE
		elseif state.verify == "notYet" then
			line = FreePetViewRules.NOT_YET_NOTE
		elseif not joined then
			line = FreePetViewRules.JOIN_NOTE
		end
	end
	return {
		key = "group",
		number = 1,
		icon = if coinsOnly then "Coins" else CrateRules.icon(CrateRules.GIFT_KIND, isOn),
		name = if coinsOnly
			then `{FreeRewardRules.LIKE_COINS} coins`
			elseif count > 1 then `{count} {TrueWordsRules.now(GiftViewRules.CRATE, isOn)}s`
			else TrueWordsRules.now(GiftViewRules.CRATE, isOn),
		line = line,
		times = if count > 1 then count else nil,
		boost = if boosts then GroupAskRules.boostSeconds(isOn) // 60 else nil,
		coins = if done
				or coinsOnly
				or state.coinsPaid == true
			then nil
			else FreeRewardRules.LIKE_COINS,
		pets = if coinsOnly then nil else CrateRules.odds(CrateRules.GIFT_KIND),
		locked = false,
		done = done,
		action = action,
		pill = if done then FreePetViewRules.YOURS else nil,
		pillIcon = if done then "Check" else nil,
	}
end

local function playGift(state: GiftViewRules.State, isOn: (string) -> boolean): Gift?
	local free = state.free
	if free == nil then
		return nil
	end
	local stage = stageOf(state)
	local goal = FreeRewardRules.PLAY_SECONDS
	local played = if free.played == free.played then math.max(0, free.played) else 0
	local done = free.playClaimed or stage >= 3
	local locked = not done and stage < 2
	local ready = not done and not locked and played >= goal
	local left = math.max(0, goal - played)
	local pill: string? = nil
	local pillIcon: string? = nil
	if done then
		pill, pillIcon = FreePetViewRules.YOURS, "Check"
	elseif locked then
		pill, pillIcon = FreePetViewRules.AFTER, CrateRules.icon(CrateRules.GIFT_KIND, isOn)
	elseif not ready then
		pill, pillIcon = `{math.ceil(left / 60)} min to go`, "Clock"
	end
	return {
		key = "play",
		number = 2,
		icon = CrateRules.icon(GiftFlowRules.PLAY_CRATE, isOn),
		name = CrateRules.goodName(isOn),
		line = FreePetViewRules.PLAY_LINE,
		bar = {
			fill = if done then 1 else math.clamp(played / goal, 0, 1),
			text = `{math.floor(math.min(played, goal) / 60)} / {goal // 60} min`,
		},
		locked = locked,
		done = done,
		action = if ready then { key = "playClaim", text = "Claim", style = "claim" } else nil,
		pill = pill,
		pillIcon = pillIcon,
	}
end

function FreePetViewRules.gifts(state: GiftViewRules.State, isOn: (string) -> boolean): { Gift }
	local out = { groupGift(state, isOn) }
	local play = playGift(state, isOn)
	if play then
		table.insert(out, play)
	end
	-- (freePetSolo) only the first gift not taken yet (the group gift crate until its Join and Claim are done), or
	-- the last once every gift is taken: nothing beside the Join to pull the eye away from it
	if isOn(FreePetViewRules.SOLO_FLAG) then
		for _, gift in out do
			if not gift.done then
				return { gift }
			end
		end
		return { out[#out] }
	end
	return out
end

-- The quiet line under the cards: the like ask (words only, nothing tied to it), or thanks once every gift is taken.
-- (freePetSolo) with `solo` the like ask is left out (""): the one card's Join is the only ask.
-- (groupCrates, issue 4511) `asks`: the kind like ask stands beside the Join after all, in its own words.
function FreePetViewRules.footer(gifts: { Gift }, solo: boolean?, asks: boolean?): string
	for _, gift in gifts do
		if not gift.done then
			if asks then
				return GroupCratesRules.LIKE_ASK
			end
			return if solo then "" else GiftViewRules.LIKE_ASK
		end
	end
	return FreePetViewRules.THANKS
end

return table.freeze(FreePetViewRules)
