--!strict
-- GroupCratesRules (issue 4511, switch groupCrates; Derek 2026-12-25: "make the reward better like 3 crates or smth"
-- and "something that prompts people to please like the game (maybe beside the free pet crate if join group, and like)
-- (but it only checks for group join since like cant be checked)"). A verified group join gives three gift crates in
-- place of one, once a save. A save that took its one crate before gets the other two once, at its next join.
-- The like is a kind ask under the free pet card's Join: a heart and one line. Nothing is tied to it and nothing says
-- it is needed; a game cannot read a like.
-- Pure, so tests/specs/GroupCratesRules.spec.luau covers it.
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))

local GroupCratesRules = {}

GroupCratesRules.FLAG = "groupCrates"
GroupCratesRules.CRATES = 3
GroupCratesRules.PAID_KEY = "groupThree" -- save.asks: this save has had all three
GroupCratesRules.LIKE_ASK = "Enjoying the game? Please like it!"

type IsOn = (flag: string) -> boolean
type Save = { crates: { [string]: number }, giftClaimed: boolean, asks: { [string]: boolean } }

function GroupCratesRules.on(isOn: IsOn): boolean
	return isOn(GroupCratesRules.FLAG) and isOn(CrateRules.FLAG) and isOn(CrateRules.GIFT_FLAG)
end

-- How many gift crates a join gives now.
function GroupCratesRules.count(isOn: IsOn): number
	return if GroupCratesRules.on(isOn) then GroupCratesRules.CRATES else 1
end

-- Marks a save just paid `count` crates for joining, so topUp never adds to it.
function GroupCratesRules.mark(save: Save, count: number)
	if count >= GroupCratesRules.CRATES then
		save.asks[GroupCratesRules.PAID_KEY] = true
	end
end

-- Gives a save that took the old gift the crates it is short of, once. Returns how many were added.
function GroupCratesRules.topUp(save: Save, isOn: IsOn): number
	if
		not GroupCratesRules.on(isOn)
		or not save.giftClaimed
		or save.asks[GroupCratesRules.PAID_KEY] == true
	then
		return 0
	end
	save.asks[GroupCratesRules.PAID_KEY] = true
	local more = GroupCratesRules.CRATES - 1
	local kind = CrateRules.GIFT_KIND
	save.crates[kind] = (save.crates[kind] or 0) + more
	return more
end

-- "a gift crate" or "3 gift crates", inside a line.
function GroupCratesRules.words(count: number): string
	return if count > 1 then `{count} gift crates` else "a gift crate"
end

function GroupCratesRules.topUpText(more: number): string
	return `{more} more gift crates for being in our group!`
end

return table.freeze(GroupCratesRules)
