--!strict
-- GroupGiftRules (issue 4748, switch groupGift): the words and rewards of the group's FREE gift on the screen
-- (HUD/GroupGiftTile) and of the card its tap opens (UI/GroupGiftCard), and the 2x coins clock (HUD/BoostClock).
-- The gift is for joining the group and nothing else: Roblox allows no reward for a like and a game cannot see one, so
-- the like is a kind ask on its own line (skill monetization-policy).
-- Pure, so tests/specs/GroupGiftRules.spec.luau covers it.
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local GroupAskRules = require(script.Parent:WaitForChild("GroupAskRules"))

local GroupGiftRules = {}

GroupGiftRules.FLAG = GroupAskRules.GIFT_FLAG
GroupGiftRules.WINDOW = "GroupGift"
GroupGiftRules.ICON = "GiftOpen"
GroupGiftRules.FREE = "FREE"
GroupGiftRules.TITLE = table.freeze({ "Join our group", "for free gifts!" }) :: { string } -- its two lines
GroupGiftRules.LIKE = "Like the game too!"
GroupGiftRules.CLAIM = "Claim"
GroupGiftRules.ANSWER_SECONDS = 6 -- after the prompt closed: with no answer from the server the card says not yet

-- The line the card shows in the like's place after a tap on Claim.
export type Note = "checking" | "notYet"
GroupGiftRules.NOTES = table.freeze({
	checking = "Checking...",
	notYet = GroupAskRules.NOT_YET,
}) :: { [string]: string }

type IsOn = (flag: string) -> boolean
export type Reward = { key: string, icon: string, says: string }

-- What a join gives this player now, in the card's order. `coins` is nil once those were paid before.
function GroupGiftRules.rewards(crates: number, coins: number?, isOn: IsOn): { Reward }
	local list: { Reward } = {
		{
			key = "crates",
			icon = CrateRules.icon(CrateRules.GIFT_KIND, isOn),
			says = if crates == 1 then "1 crate" else `{crates} crates`,
		},
	}
	if GroupAskRules.boosts(isOn) then
		table.insert(list, {
			key = "boost",
			icon = "ShopCoins2x", -- two stacks of coins with the 2x in the picture itself
			says = `{GroupAskRules.boostSeconds(isOn) // 60} min`,
		})
	end
	if coins and coins > 0 then
		table.insert(list, { key = "coins", icon = "Coins", says = `{coins} coins` })
	end
	return list
end

-- The 2x coins clock's words, "9:41", or nil when none runs. `untilAt` is CheckinRules.LUCKY_ATTRIBUTE's value and
-- `now` the server's time.
function GroupGiftRules.clock(untilAt: unknown, now: number): string?
	if type(untilAt) ~= "number" or untilAt ~= untilAt then
		return nil
	end
	local left = math.ceil(untilAt - now)
	if left <= 0 then
		return nil
	end
	if left >= 3600 then
		return string.format("%d:%02d:%02d", left // 3600, left // 60 % 60, left % 60)
	end
	return string.format("%d:%02d", left // 60, left % 60)
end

return table.freeze(GroupGiftRules)
