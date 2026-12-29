--!strict
-- FirstWallRules (switch firstWalls, issue 5200; Derek 2026-12-29: "give them a crate for it early and then show them how
-- to equip it so they can see the different spa looks changes up and might stay in game to decorate more").
--   * The Main Quest "Open a crate" (QUEST) also pays one Cosmetic Crate to a player with no patterned wallpaper.
--   * While a player has none, their next Cosmetic Crate, from anywhere, holds the four WALLS alone, 25% each. MARK beside
--     the looks owned (CosmeticCrateRules.OWNED_ATTRIBUTE) says so, so the card, the Market's odds, the roll and its
--     strip all read the same list. The luck count stands still meanwhile and is not shown.
--   * The wallpaper does not go on by itself: the arrow (FirstWallController) leads to the crate, then to "Equip now" on
--     its pop up, or to its tile in Spa decor when that was missed. Once it is on the windows shut, so the walls show.
-- Pure, so tests/specs/FirstWallRules.spec.luau covers it.
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
local PatternLookRules = require(script.Parent:WaitForChild("PatternLookRules"))

local FirstWallRules = {}

FirstWallRules.FLAG = "firstWalls"
-- What the wallpaper needs to be won, worn and shown, and the arrow to wait its turn
FirstWallRules.NEEDS = table.freeze({
	PatternLookRules.FLAG,
	PatternLookRules.MORE_FLAG,
	"passWear",
	"catPass",
	"cosmeticCrates",
	"arrowHold",
}) :: { string }
FirstWallRules.WALLS = table.freeze({ "Hearts", "Clouds", "Daisies", "Checkers" }) :: { string }
FirstWallRules.RARITY = "Rare"
FirstWallRules.MARK = "FirstWall"
FirstWallRules.QUEST = "crate1" -- GuideRules quest id
FirstWallRules.CRATES = 1
-- The arrow leads to an unopened crate only on the quests right after the ones that give one
FirstWallRules.LEAD_STEPS = table.freeze({ petJo = true, hotel = true }) :: { [string]: boolean }
FirstWallRules.SECONDS = 120 -- the most the arrow leads to the crate, and again to putting the wallpaper on
FirstWallRules.CALM = 2 -- seconds after the roll and its pop up before the arrow looks for another way

type IsOn = (flag: string) -> boolean

function FirstWallRules.on(isOn: IsOn?): boolean
	local ask = isOn or LiveFlags.isOn
	for _, flag in FirstWallRules.NEEDS do
		if not ask(flag) then
			return false
		end
	end
	return ask(FirstWallRules.FLAG)
end

-- Whether the next Cosmetic Crate of a player with the save's catPass.wear `wear` is the wallpaper one.
function FirstWallRules.due(wear: unknown, isOn: IsOn?): boolean
	return FirstWallRules.on(isOn) and #PatternLookRules.owned(wear) == 0
end

-- The Cosmetic Crates the Main Quest `id` pays on top, nil for none.
function FirstWallRules.questCrates(id: string, wear: unknown, isOn: IsOn?): number?
	return if id == FirstWallRules.QUEST and FirstWallRules.due(wear, isOn)
		then FirstWallRules.CRATES
		else nil
end

function FirstWallRules.isWall(id: unknown): boolean
	return type(id) == "string" and table.find(FirstWallRules.WALLS, id) ~= nil
end

function FirstWallRules.marked(owned: { string }): boolean
	return table.find(owned, FirstWallRules.MARK) ~= nil
end

-- Whether the arrow leads to the held crate: `step` is the current Main Quest, `spent` the seconds it already did.
function FirstWallRules.leads(
	step: string?,
	held: number,
	owned: { string },
	spent: number
): boolean
	return step ~= nil
		and FirstWallRules.LEAD_STEPS[step] == true
		and held > 0
		and FirstWallRules.marked(owned)
		and spent < FirstWallRules.SECONDS
end

return table.freeze(FirstWallRules)
