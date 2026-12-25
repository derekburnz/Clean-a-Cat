--!strict
-- FreePetSignRules (issue 4054, switch freePetSign; Derek 2026-12-22: "make the free pet for joining group obvious
-- like this as it pulls lots of group joins", with a picture of another game's reward board as a guide to how clear
-- it should be, nothing of it copied). With the switch on the town's Spot_Gift stands CleanACat_Prop_FreePetSign in
-- the free pet stand's place (TownPropRules: the Gift prop's swap over its swap): one giant gift crate whose whole
-- front is a board, the gift crate's pets still popping out of its top (FreePetShowRules). This says what the board
-- and the words over it show, from the same gifts the free pet card draws (FreePetViewRules.gifts), so the sign and
-- the card never disagree:
--   the words   "FREE PET!" in big letters over the stand in place of its small name, only while the stand still
--               holds a gift for this player (GroupStandRules.left): a mark that tells the truth
--   the tile    the pet that is popping out of the crate now, with its rarity, its name and its chance from the
--               gift crate (every pet takes its turn, so no one pet is promised); the crate or the coins for a gift
--               with no pets; a tick once it is taken. The coins that come with the pet stay on the card
--   the ask     "Join the group" and "Get a free pet": plainly what the pet is for
--   the button  what the card's own button says now (Join with the group's picture, Claim with the gift's), or why
--               it waits (the clock and the minutes to go), or "Yours!" with a tick
-- A tap on the board opens the free pet card, where the real Join and Claim are: the board fires nothing.
--
--   stands(asset)                 whether a placed stand is the sign
--   loud(station, asset, left)    whether the big words hang over it
--   gift(gifts)                   the one gift the board is about: the first not taken, or the last
--   view(gifts, showing)          the board for those gifts, with pet `showing` on the tile
--   key(view)                     one string per look, so the board is drawn again only when it changes
--   reach(distance)               whether a tap from that far opens the card
-- (freePetWait, issue 4180; Derek 2026-12-23: "free pet text still shows when its just the 30 min crate left, change
-- it to be something else while waiting and a red exclamation mark (when outside) when the 30 min reward is rdy and
-- unclaimed") With that switch on the words over the stand follow what it still holds, so they never promise a pet
-- that is taken:
--   the pet is left          "FREE PET!" as before (on the sign), else the stand's own name
--   the crate counts down    a calm name in the usual pill, "Crate in 12 min": nothing to take yet, so not loud
--   the crate is ready       "FREE CRATE!", big on the sign, under the stand's red "!" (GroupStandRules.ready)
--   nothing is left          the plain name "Gifts": no free pet, no mark
-- The board under the words already shows the crate's picture, its bar and the clock, so each state reads from
-- pictures alone.
--   state(stand)                       "pet", "wait", "ready" or "done" for GroupStandRules' view of the player
--   waitName(played)                   the calm name with the whole minutes to go
--   name(station, asset, stand, sign)  the words and whether they are loud; nil keeps what the stand had
-- Pure, so tests/specs/FreePetSignRules.spec.luau covers it; UI/FreePetSign draws it, FreePetSignController hangs it.
local FreePetViewRules = require(script.Parent:WaitForChild("FreePetViewRules"))
local FreeRewardRules = require(script.Parent:WaitForChild("FreeRewardRules"))
local GroupCratesRules = require(script.Parent:WaitForChild("GroupCratesRules"))
local GroupStandRules = require(script.Parent:WaitForChild("GroupStandRules"))

local FreePetSignRules = {}

FreePetSignRules.FLAG = "freePetSign"
FreePetSignRules.ASSET = "CleanACat_Prop_FreePetSign"
FreePetSignRules.STATION = "Gift" -- GroupStandRules.STATION: the town's Spot_Gift
FreePetSignRules.SCREEN = "Screen" -- the part the board is drawn on (its Front face)
FreePetSignRules.HEADLINE = "FREE PET!"
FreePetSignRules.MANY_HEADLINE = `{GroupCratesRules.CRATES} FREE PETS!` -- (groupCrates, issue 4511) a pet in each crate
FreePetSignRules.TAP_REACH = 40 -- studs from the stand within which a tap on the board opens the card
FreePetSignRules.WAIT_FLAG = "freePetWait" -- issue 4180: the words follow what the stand still holds
FreePetSignRules.READY_HEADLINE = "FREE CRATE!" -- the playtime crate can be taken now
FreePetSignRules.DONE_NAME = "Gifts" -- every gift is taken

FreePetSignRules.JOIN_TITLE = "Join the group"
FreePetSignRules.JOIN_LINE = "Get a free pet"
FreePetSignRules.CLAIM_TITLE = "You joined!"
FreePetSignRules.CLAIM_LINE = "Take your free pet"
FreePetSignRules.JOIN_MANY = `Get {GroupCratesRules.CRATES} free pets`
FreePetSignRules.CLAIM_MANY = `Take your {GroupCratesRules.CRATES} free pets`
FreePetSignRules.COINS_LINE = "For joining the group"
FreePetSignRules.DONE_TITLE = "All yours!"
FreePetSignRules.GROUP_ICON = "Friends" -- two cats and a heart (UI/HUD/Icons)
FreePetSignRules.DONE_ICON = "Check"

export type Tile = {
	pet: string?, -- a pet's picture (Portraits.drawPet), with `rarity` and `chance`
	rarity: string?,
	chance: string?, -- "12%": the pet's chance from the gift crate
	icon: string?, -- with no pet: this picture (UI/HUD/Icons), the crate or the coins
	name: string,
	done: boolean, -- a tick on the tile
}
-- style: "join" (blue) and "claim" (green) are the card's buttons; "wait" (pale, with the clock) and "done" (pale
-- green, with the tick) are not buttons, so they are drawn flat. `icon`: the picture beside the words
export type Button = { text: string, style: string, icon: string? }
export type View = {
	tile: Tile,
	title: string,
	line: string,
	bar: { fill: number, text: string }?, -- the playtime gift's bar, in the line's place
	button: Button,
}

function FreePetSignRules.stands(asset: any): boolean
	return asset == FreePetSignRules.ASSET
end

-- `left`: the stand still holds a gift for this player (GroupStandRules.left).
function FreePetSignRules.loud(station: string, asset: any, left: boolean): boolean
	return station == FreePetSignRules.STATION and FreePetSignRules.stands(asset) and left
end

-- The loud words over the stand while the group gift is left.
function FreePetSignRules.headline(isOn: (string) -> boolean): string
	return if GroupCratesRules.count(isOn) > 1
		then FreePetSignRules.MANY_HEADLINE
		else FreePetSignRules.HEADLINE
end

-- (freePetWait) What the stand holds for this player: "pet" (the group gift is still to take), "wait" (only the
-- playtime crate, its minutes not played yet), "ready" (that crate can be taken now) or "done" (nothing left).
-- Without giftFlow (no stage) the stand holds only the group gift.
function FreePetSignRules.state(stand: GroupStandRules.View): string
	local stage = stand.stage
	if stage == nil then
		return if stand.claimed then "done" else "pet"
	end
	if stage <= 1 then
		return "pet"
	end
	if stage >= 3 or stand.playClaimed then
		return "done"
	end
	return if stand.played >= FreeRewardRules.PLAY_SECONDS then "ready" else "wait"
end

-- (freePetWait) The calm name while the crate counts down, in whole minutes as the card's pill counts them.
function FreePetSignRules.waitName(played: number): string
	local left =
		math.max(0, FreeRewardRules.PLAY_SECONDS - (if played == played then played else 0))
	return `Crate in {math.max(1, math.ceil(left / 60))} min`
end

-- (freePetWait) The words over the free pet stand and whether they are loud. Nil: the stand keeps what it had (not
-- the free pet stand, or the pet is still to take). `sign`: freePetSign is on, so the sign may wear loud words.
function FreePetSignRules.name(
	station: string,
	asset: any,
	stand: GroupStandRules.View,
	sign: boolean
): (string?, boolean)
	if station ~= FreePetSignRules.STATION then
		return nil, false
	end
	local state = FreePetSignRules.state(stand)
	if state == "wait" then
		return FreePetSignRules.waitName(stand.played), false
	elseif state == "ready" then
		return FreePetSignRules.READY_HEADLINE, sign and FreePetSignRules.stands(asset)
	elseif state == "done" then
		return FreePetSignRules.DONE_NAME, false
	end
	return nil, false
end

function FreePetSignRules.gift(gifts: { FreePetViewRules.Gift }): FreePetViewRules.Gift?
	for _, gift in gifts do
		if not gift.done then
			return gift
		end
	end
	return gifts[#gifts]
end

-- A percent as the windows write it: whole numbers plain, else one decimal place.
local function percentText(percent: number): string
	local tenths = math.floor(percent * 10 + 0.5)
	if tenths % 10 == 0 then
		return `{tenths // 10}%`
	end
	return `{tenths / 10}%`
end

local function tileOf(gift: FreePetViewRules.Gift, showing: string?): Tile
	local pets = gift.pets
	if pets and #pets > 0 then
		local odds = pets[1]
		for _, entry in pets do
			if entry.pet == showing then
				odds = entry
				break
			end
		end
		return {
			pet = odds.pet,
			rarity = odds.rarity,
			chance = percentText(odds.percent),
			name = odds.pet,
			done = gift.done,
		}
	end
	return { icon = gift.icon, name = gift.name, done = gift.done }
end

-- The board for `gifts` (FreePetViewRules.gifts), nil with none. `showing`: the pet popping out of the crate now.
function FreePetSignRules.view(gifts: { FreePetViewRules.Gift }, showing: string?): View?
	local gift = FreePetSignRules.gift(gifts)
	if gift == nil then
		return nil
	end
	local tile = tileOf(gift, showing)
	if gift.done then
		return {
			tile = tile,
			title = FreePetSignRules.DONE_TITLE,
			line = FreePetViewRules.THANKS,
			button = {
				text = gift.pill or FreePetViewRules.YOURS,
				style = "done",
				icon = FreePetSignRules.DONE_ICON,
			},
		}
	end
	local action = gift.action
	local claims = action ~= nil and action.style == "claim"
	local button: Button = { text = gift.pill or "", style = "wait", icon = gift.pillIcon }
	if action then
		-- Join shows who to join; Claim shows what is taken
		local picture: string? = if claims then gift.icon else FreePetSignRules.GROUP_ICON
		local pressed: Button = { text = action.text, style = action.style, icon = picture }
		button = pressed
	end
	if gift.key == "play" then
		return {
			tile = tile,
			title = gift.line,
			line = "",
			bar = gift.bar,
			button = button,
		}
	end
	local line = if claims then FreePetSignRules.CLAIM_LINE else FreePetSignRules.JOIN_LINE
	if gift.times then
		line = if claims then FreePetSignRules.CLAIM_MANY else FreePetSignRules.JOIN_MANY
	end
	if tile.pet == nil then
		line = FreePetSignRules.COINS_LINE -- an old save with the crate taken: only the coins are left
	end
	-- the answer to the last Join or Claim press, as the card says it
	if gift.line == FreePetViewRules.WAIT_NOTE or gift.line == FreePetViewRules.NOT_YET_NOTE then
		line = gift.line
	end
	return {
		tile = tile,
		title = if claims then FreePetSignRules.CLAIM_TITLE else FreePetSignRules.JOIN_TITLE,
		line = line,
		button = button,
	}
end

function FreePetSignRules.key(view: View?): string
	if view == nil then
		return ""
	end
	local tile, button, bar = view.tile, view.button, view.bar
	return table.concat({
		tile.pet or "",
		tile.rarity or "",
		tile.chance or "",
		tile.icon or "",
		tile.name,
		tostring(tile.done),
		view.title,
		view.line,
		if bar then `{math.floor(bar.fill * 1000)}:{bar.text}` else "",
		button.text,
		button.style,
		button.icon or "",
	}, "|")
end

function FreePetSignRules.reach(distance: number): boolean
	return distance == distance and distance <= FreePetSignRules.TAP_REACH
end

return table.freeze(FreePetSignRules)
