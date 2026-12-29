--!strict
-- GroupAskRules: the group tile (switch groupAsk, issue 4507; Derek 2026-12-25: "not as many people joining group ...
-- prompt people to join group randomly after like 3rd tutorial step (and say it gives 2x coins for 15 minutes or smth
-- and do that)", then "a popup on screen that takes place of the starter pack until its done (or declined then replace
-- that area with the starter pack)"). One small tile stands where the Starter Pack's offer stands (HUD/GroupTile):
-- the free pet crate, 2x coins for 15 minutes, a green Join and an X. It shows from the end of the tutorial or the
-- first goal's claim, never opens a menu and never moves over anything.
--   Join   Roblox's own join prompt, then the one way in every group gift takes (VerifyGroup, GiftService): the server
--          asks Roblox about the group itself and pays the crate, the 150 coins and the boost together, once a save.
--   X      saved: the tile never comes back for this save and the Starter Pack has the spot. The gift stays in Rewards
--          and at the free pet stand.
-- Roblox's answer about a join made a moment ago can be old on the server for a minute (its staff's note on
-- PromptJoinAsync), so when the prompt said joined the server looks again at LOOKS and at the next join; the prompt's
-- own word is never enough to be paid.
-- The boost is the check in card's Lucky Hour (CheckinRules): the time is added to one already running, a hand wash
-- never pays more than double for it, and it counts down only while the player plays.
-- (groupGift, issue 4748; Derek 2026-12-27) The tile is an open gift with FREE under it and its tap opens the reward card
-- (GroupGiftRules, UI/GroupGiftCard), whose Claim is the Join. The join's 2x coins then run 10 minutes, its own time
-- (GroupAskRules.boostSeconds), and a player the server already found in the group is not asked.
-- (packAfterGift, issue 5143) An offer that stood on the screen for PASS_SECONDS with no tap is passed over for this
-- visit: it leaves the spot and the Starter Pack's 20 minutes start. Nothing is saved as declined: the gift stays in
-- Rewards and at the stand, and the offer may come back on a later visit once the pack's minutes are over.
-- Pure, so tests/specs/GroupAskRules.spec.luau covers it.
local CheckinRules = require(script.Parent:WaitForChild("CheckinRules"))
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local GiftRules = require(script.Parent:WaitForChild("GiftRules"))
local GroupCratesRules = require(script.Parent:WaitForChild("GroupCratesRules"))
local GuideRules = require(script.Parent:WaitForChild("GuideRules"))
local StarterRules = require(script.Parent:WaitForChild("StarterRules"))

local GroupAskRules = {}

GroupAskRules.FLAG = "groupAsk"
GroupAskRules.ATTRIBUTE = "GroupAskDue" -- Player attribute: true while the tile has the spot
GroupAskRules.REMOTE = "ReportGroupAsk"
GroupAskRules.NO_KEY = "groupNo" -- save.asks: the player tapped the X
GroupAskRules.WAIT_KEY = "groupWait" -- save.asks: joined by the prompt's word, not seen by the server yet
GroupAskRules.FROM_SECONDS = StarterRules.SHOW_FROM -- of play: when the Starter Pack would take the spot
GroupAskRules.FROM_PLACE = 2 -- or this goal of the guide's list: the first one is claimed
GroupAskRules.BOOST_SECONDS = CheckinRules.LUCKY_SECONDS
GroupAskRules.GIFT_FLAG = "groupGift"
GroupAskRules.GIFT_BOOST_SECONDS = 10 * 60 -- (groupGift) Derek: "2x coins for 10 minutes would be good"
GroupAskRules.PASS_FLAG = "packAfterGift"
GroupAskRules.PASS_SECONDS = 2 * 60 -- (packAfterGift) on the screen with no tap: the offer is passed over
GroupAskRules.PASS_AGAIN = 10 -- seconds until the device says so again, if the offer still stands
GroupAskRules.PASS_SLACK = 5 -- the server's own count may be this much behind the device's
GroupAskRules.LOOKS = table.freeze({ 5, 15, 35, 65, 95 }) :: { number } -- seconds after a join the server looks again
GroupAskRules.JOINED = "joined" -- VerifyGroup's argument when the prompt said the player is in the group
GroupAskRules.THANKS = "Thanks for joining! Your gift is on its way"
GroupAskRules.NOT_YET = "Not in the group yet" -- (issue 4562) an error or a request still to be accepted
GroupAskRules.BOOST_LINE = "2x coins"

GroupAskRules.FUNNEL = "group_v1"
GroupAskRules.STEPS = table.freeze({ "shown", "tapped", "joined" }) :: { string }

-- The switches the tile's words read (GroupCratesRules.count and boosts).
GroupAskRules.WORD_FLAGS = table.freeze({
	GroupCratesRules.FLAG,
	CrateRules.GIFT_FLAG,
	CheckinRules.FLAG,
	CheckinRules.PLUS_FLAG,
	CheckinRules.BEST_FLAG,
	GroupAskRules.GIFT_FLAG,
}) :: { string }

type IsOn = (flag: string) -> boolean

-- The tile's Join needs the free pet gift, its verified join and the join prompt.
function GroupAskRules.on(isOn: IsOn): boolean
	return isOn(GroupAskRules.FLAG)
		and isOn(GiftRules.FLAG)
		and isOn(CrateRules.FLAG)
		and isOn(GiftRules.VERIFY_FLAG)
		and isOn(GiftRules.JOIN_PROMPT_FLAG)
end

-- Whether a join pays the coin boost: only while the check in card runs its clock.
function GroupAskRules.boosts(isOn: IsOn): boolean
	return GroupAskRules.on(isOn) and isOn(CheckinRules.FLAG) and CheckinRules.plusOn(isOn)
end

-- (groupGift) Whether the FREE gift and its reward card stand in for the white tile.
function GroupAskRules.gifts(isOn: IsOn): boolean
	return GroupAskRules.on(isOn) and isOn(GroupAskRules.GIFT_FLAG)
end

-- Seconds of 2x coins a join pays now. Every word and payment reads it here; Lucky Hour keeps its own.
function GroupAskRules.boostSeconds(isOn: IsOn): number
	return if GroupAskRules.gifts(isOn)
		then GroupAskRules.GIFT_BOOST_SECONDS
		else GroupAskRules.BOOST_SECONDS
end

-- Which goal of the guide's list the player is on (1 the first), 0 with no guide.
function GroupAskRules.place(at: unknown): number
	if type(at) ~= "number" or at ~= at then
		return 0
	end
	local _, base = GuideRules.listAt(at)
	return at - base
end

export type State = {
	played: number, -- seconds of play, all visits
	place: number, -- GroupAskRules.place
	claimed: boolean, -- the group's gift is theirs
	declined: boolean,
	waiting: boolean, -- joined, the gift on its way
	member: boolean?, -- (groupGift) the server found them in the group: not asked to join
	passed: boolean?, -- (packAfterGift) ignored for PASS_SECONDS on this visit
	packRuns: boolean?, -- (starterTwenty) the Starter Pack's 20 minutes run: the spot is the pack's until they end
}

-- Whether the player is far enough in for an offer in this spot.
function GroupAskRules.from(state: State): boolean
	return state.played >= GroupAskRules.FROM_SECONDS or state.place >= GroupAskRules.FROM_PLACE
end

function GroupAskRules.due(state: State): boolean
	if state.claimed or state.declined or state.waiting or state.member or state.packRuns then
		return false
	end
	return not state.passed and GroupAskRules.from(state)
end

-- (packAfterGift) Whether an ignored offer gives its spot to the pack: only while the pack's 20 minutes are still to
-- come (`started`), or the gift would leave for nothing.
function GroupAskRules.passes(isOn: IsOn, started: boolean): boolean
	return GroupAskRules.on(isOn)
		and isOn(GroupAskRules.PASS_FLAG)
		and isOn(StarterRules.FLAG)
		and isOn(StarterRules.TWENTY_FLAG)
		and not started
end

-- (packAfterGift) Whether the gift's tab in Rewards is there before GiftRules.LIGHT_AT of play: once the pack has the
-- spot (`started`), the tab is the gift's way in, so there is no time when neither shows.
function GroupAskRules.lights(isOn: IsOn, started: boolean): boolean
	return started and GroupAskRules.on(isOn) and isOn(GroupAskRules.PASS_FLAG)
end

-- (packAfterGift) The device's count of seconds the offer was on the screen, one look later, and whether to tell the
-- server now. A tap sets the count back to 0; a hidden offer (a wash, an open window or card) holds it.
function GroupAskRules.ignored(count: number, shown: boolean, passed: number): (number, boolean)
	local now = if shown then count + passed else count
	if now >= GroupAskRules.PASS_SECONDS then
		return GroupAskRules.PASS_SECONDS - GroupAskRules.PASS_AGAIN, true
	end
	return now, false
end

-- (starterTwenty, issue 4746) Whether the Starter Pack's 20 minutes may start: the group offer was answered (its X, a
-- join, or the server found a member, who is never asked) or passed over (packAfterGift). `asks` is GroupAskRules.on: with no group offer in the game
-- the pack waits for nothing. `settled` (CalmRules) holds it back only for a player who answered nothing by hand.
function GroupAskRules.packReady(asks: boolean, state: State, settled: boolean): boolean
	if not GroupAskRules.from(state) then
		return false
	end
	if asks then
		if state.claimed or state.declined or state.waiting then
			return true
		end
		if not state.member and not state.passed then
			return false
		end
	end
	return settled
end

export type Report = "shown" | "open" | "join" | "no" | "ignored" -- open: (groupGift) the gift was tapped

function GroupAskRules.cleanReport(raw: unknown): Report?
	if raw == "shown" or raw == "open" or raw == "join" or raw == "no" or raw == "ignored" then
		return raw :: Report
	end
	return nil
end

-- What the device sends after the join prompt closed with Roblox's `status` (Enum.GroupMembershipStatus's name, nil
-- when the prompt failed): JOINED, or true for "look now", or nil to send nothing. `quiet` is the tile's own Join: a
-- player who closed the prompt there is told nothing.
function GroupAskRules.afterPrompt(status: string?, quiet: boolean): (true | string)?
	if status == "Joined" or status == "AlreadyMember" then
		return GroupAskRules.JOINED
	end
	if quiet and status == "None" then
		return nil
	end
	return true
end

-- The notice for a paid join: what came, all in one line. `seconds` is the boost's time (boostSeconds).
function GroupAskRules.paidText(
	gift: string?,
	coins: number,
	boost: boolean,
	seconds: number?
): string
	local parts: { string } = {}
	if gift then
		table.insert(parts, gift)
	end
	if coins > 0 then
		table.insert(parts, `{coins} coins`)
	end
	if boost then
		table.insert(
			parts,
			`{CheckinRules.LUCKY_TIMES}x wash coins for {(seconds or GroupAskRules.BOOST_SECONDS) // 60} minutes`
		)
	end
	local last = table.remove(parts)
	local list = if last == nil
		then nil
		elseif #parts == 0 then last
		else `{table.concat(parts, ", ")} and {last}`
	return if list then `Thanks for joining! You got {list}` else "Thanks for joining us!"
end

return table.freeze(GroupAskRules)
