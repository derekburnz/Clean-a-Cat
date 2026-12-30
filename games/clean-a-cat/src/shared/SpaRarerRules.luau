--!strict
-- SpaRarerRules: each Spa Level brings rarer cats more often, and the game says so (switch spaRarer, issue 5218; Derek
-- 2026-12-29: "the upgrading tier of spa make it explain that more rare cats come with each spa tier (can show some if
-- wanted, or have a scripted legendary after upgrading to tier 2) and make that actually true").
--   * The chances: CatRules' own table for each Spa Level, on top of the star steps. The server works out one tier
--     number (tier) and sets it on the Player; the rolls, the board, the Index, the line and the hotel all read it.
--   * The Build window's Spa Level bar shows a Rare, an Epic and a Legendary cat with the chances the next level brings
--     (brings), at the player's own stars and bonuses, so they are the numbers rolled once it stands.
--   * The legend: after Spa Level 2 the next customer to walk in brings a Legendary (KIND). It is a present, not a roll.
--     A spa already at Level 2 whose Index has no washed Legendary gets one too, once a visit to the game, so leaving
--     right after the level up loses nothing. No save field. Helpers leave it to the player. It waits as long as a
--     special visitor, and comes again if it leaves unwashed (issue 5351).
-- Pure, so tests/specs/SpaRarerRules.spec.luau covers it; the server's side is SpaRarerService.
local CatRules = require(script.Parent:WaitForChild("CatRules"))
local HeartRules = require(script.Parent:WaitForChild("HeartRules"))
local SpaTierRules = require(script.Parent:WaitForChild("SpaTierRules"))

local SpaRarerRules = {}

SpaRarerRules.FLAG = "spaRarer"
SpaRarerRules.LEGEND_LEVEL = 2 -- the level the scripted Legendary comes after
SpaRarerRules.RARITY = "Legendary"
SpaRarerRules.KIND = "Rainbow"
SpaRarerRules.DIRT = 3 -- the lowest level a Legendary is rolled at (DirtRules.BIG_CHANCES): not the longest wash
SpaRarerRules.ATTRIBUTE = "SpaLegendCat" -- Player attribute: its kind from its walk in until it is paid for, else nil
SpaRarerRules.AFTER_SECONDS = 8 -- after a level up, so the street scene (spaLevelScene) is over first
SpaRarerRules.AGAIN_SECONDS = 45 -- after it left unwashed, before it is owed again

SpaRarerRules.SAY = "More rare cats"
SpaRarerRules.LINE = "Brings more rare cats"
SpaRarerRules.LEGEND_NOTICE = "A Legendary cat is here! Higher Spa Levels bring more rare cats"
SpaRarerRules.LEVEL_NOTICE = "Your new Spa Level brings more rare cats!"

-- The cats the Build bar shows, one a rarity: the plainest to tell apart at a small size.
SpaRarerRules.FACES = table.freeze({
	table.freeze({ rarity = "Rare", cat = "Sapphire" }),
	table.freeze({ rarity = "Epic", cat = "Galaxy" }),
	table.freeze({ rarity = "Legendary", cat = "Rainbow" }),
}) :: { { rarity: string, cat: string } }

type IsOn = (flag: string) -> boolean
export type Face = { rarity: string, cat: string, percent: string }

-- The Spa Level whose chances count for a save with `stations`: 1 while a switch it needs is off.
function SpaRarerRules.level(stations: { [string]: boolean }, isOn: IsOn): number
	if not (isOn(SpaRarerRules.FLAG) and isOn(SpaTierRules.FLAG)) then
		return SpaTierRules.FIRST
	end
	return SpaTierRules.tier(stations)
end

-- The tier number (CatRules.TABLES) for a save with `stars` and `stations`.
function SpaRarerRules.tier(stars: number, stations: { [string]: boolean }, isOn: IsOn): number
	return CatRules.tierFor(stars, isOn, SpaRarerRules.level(stations, isOn))
end

-- A chance as the bar writes it: from 10 up to the nearest whole percent, as three of "24.5%" side by side touch on
-- the smallest phone. The Index and the board print the exact one.
function SpaRarerRules.percent(chance: number): string
	return CatRules.percentText(if chance >= 10 then math.round(chance) else chance)
end

-- What Spa Level `level` brings a spa whose chance tier is `now` (CatRules.TIER_ATTRIBUTE), for the Build bar; nil with
-- the switch off or where that level changes no chance. `rarer` and `rush` as the rolls have them.
function SpaRarerRules.brings(
	level: number?,
	now: unknown,
	rarer: number?,
	rush: number?,
	isOn: IsOn
): { Face }?
	if level == nil or not (isOn(SpaRarerRules.FLAG) and isOn(SpaTierRules.FLAG)) then
		return nil
	end
	local current = CatRules.cleanTier(now)
	local steps = #CatRules.TIERS
	local tier = CatRules.cleanTier((2 + level) * steps + CatRules.tierStep(current))
	if current <= (#CatRules.TABLES - 3) * steps or tier <= current then
		return nil -- an older table is rolled (payBalance or legendLess off), or the spa is there already
	end
	local chances = CatRules.chancesAt(tier, rarer, rush)
	local out: { Face } = {}
	for _, face in SpaRarerRules.FACES do
		table.insert(out, {
			rarity = face.rarity,
			cat = face.cat,
			percent = SpaRarerRules.percent(chances[face.rarity]),
		})
	end
	return out
end

-- The scripted cat, from the Legendary cats in the game now: KIND, or the first of them while KIND is not in.
function SpaRarerRules.kind(legends: { string }): string?
	return if table.find(legends, SpaRarerRules.KIND) then SpaRarerRules.KIND else legends[1]
end

-- The scripted cat's heart bar in seconds: a special visitor's (issue 5351). `fast` is the switch barsFaster.
function SpaRarerRules.lasts(fast: boolean): number
	local seconds = HeartRules.SECONDS.Special
	return if fast then HeartRules.faster(seconds) else seconds
end

-- Whether a Cat Index has a washed Legendary.
function SpaRarerRules.hasLegend(index: { [string]: any }): boolean
	for name, entry in index do
		if entry.washed and CatRules.rarityOf(name) == SpaRarerRules.RARITY then
			return true
		end
	end
	return false
end

-- Whether the cat is owed when the spa's level is now `level`: it just rose past `was` (nil: the save only loaded) to
-- LEGEND_LEVEL, or the spa is there already and never washed one.
function SpaRarerRules.owed(was: number?, level: number, hasLegend: boolean): boolean
	if level < SpaRarerRules.LEGEND_LEVEL then
		return false
	end
	return not hasLegend or (was ~= nil and was < SpaRarerRules.LEGEND_LEVEL)
end

-- A Legendary already in `line`, or nil: that one is the present then, never a second beside it.
function SpaRarerRules.inLine(line: { string }): string?
	for _, kind in line do
		if CatRules.rarityOf(kind) == SpaRarerRules.RARITY then
			return kind
		end
	end
	return nil
end

-- Whether a cat of `kind` is the one the server named (`attribute`, as read from the Player).
function SpaRarerRules.isCat(on: boolean, attribute: unknown, kind: unknown): boolean
	return on and type(kind) == "string" and attribute == kind
end

return table.freeze(SpaRarerRules)
