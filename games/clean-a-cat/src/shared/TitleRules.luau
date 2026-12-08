--!strict
-- TitleRules: achievement titles (issue 2184 part 2, switch achievementTitles, with achievements; spec
-- docs/design/clean-a-cat/features/tiered-achievements.md). Tiers 3, 5 and 7 of each achievement track unlock a
-- title once claimed. Every title owned gives a small bonus of its perk; the one title worn gives a bigger one in
-- place of its small one, and shows on the player's spa sign. The perks are the pet perks (PerkRules.EXTRA: rare
-- cats, patience, faster wash, faster helpers), never coins, and PetService adds them with the pets' and the Cat
-- Index's under PerkRules' caps, so no mix can pass a cap. Each title shows its perk's picture and "+N%".
-- The worn title is saved in save.achievements.worn. Pure, so tests/specs/TitleRules.spec.luau covers it.
local AchievementRules = require(script.Parent:WaitForChild("AchievementRules"))

local TitleRules = {}

TitleRules.FLAG = "achievementTitles"
TitleRules.WEAR_REMOTE = "RequestWearTitle" -- client to server: a title key, or "" to wear none
TitleRules.ATTRIBUTE = "SpaTitle" -- Player attribute: the worn title's key (nil for none), for every client's sign

-- The share of its perk a title gives, by the tier that unlocks it.
TitleRules.OWNED = 0.01 -- each title owned and not worn
TitleRules.WORN = table.freeze({ [3] = 0.03, [5] = 0.05, [7] = 0.08 }) :: { [number]: number }

-- The perk's picture (CrateViewRules' slot bits use the same).
TitleRules.PERK_ICON = table.freeze({
	rarer = "Sparkle",
	patience = "Heart",
	speed = "ShopGoldenSponge",
	helperSpeed = "Helper",
}) :: { [string]: string }

export type Title = {
	key: string,
	track: string, -- an AchievementRules track key
	tier: number, -- the tier of that track that unlocks it
	name: string,
	perk: string, -- one of PerkRules.EXTRA
	color: string, -- hex, the name's colour on the card and the sign
}

local function title(track: string, tier: number, name: string, perk: string, color: string): Title
	return table.freeze({
		key = `{track}{tier}`,
		track = track,
		tier = tier,
		name = name,
		perk = perk,
		color = color,
	}) :: Title
end

local BRONZE, SILVER, GOLD = "B5651D", "5B7FA6", "C98A00"

local function three(track: string, names: { string }, perk: string): { Title }
	return {
		title(track, 3, names[1], perk, BRONZE),
		title(track, 5, names[2], perk, SILVER),
		title(track, 7, names[3], perk, GOLD),
	}
end

local list: { Title } = {}
for _, group in
	{
		three("wash", { "Suds Helper", "Suds Pro", "Suds Legend" }, "speed"),
		three("stars", { "Star Groomer", "Star Stylist", "Superstar" }, "patience"),
		three("coins", { "Saver", "Big Earner", "Coin Royal" }, "helperSpeed"),
		three("crates", { "Crate Finder", "Lucky Paws", "Crate Master" }, "rarer"),
		three("dirty", { "Mud Buster", "Mud Hero", "Mud Legend" }, "speed"),
		three("bows", { "Ribbon Fan", "Bow Artist", "Bow Star" }, "patience"),
	}
do
	for _, t in group do
		table.insert(list, t)
	end
end
TitleRules.TITLES = table.freeze(list) :: { Title }

local BY_KEY: { [string]: Title } = {}
for _, t in TitleRules.TITLES do
	BY_KEY[t.key] = t
end

function TitleRules.get(key: string): Title?
	return BY_KEY[key]
end

type IsOn = (flag: string) -> boolean

local function trackShown(t: Title, isOn: IsOn): boolean
	local track = AchievementRules.get(t.track)
	return track ~= nil and AchievementRules.shown(track, isOn)
end

-- Whether `record` owns title `t`: its tier is claimed, and its track's switch is on.
function TitleRules.owns(record: AchievementRules.Record, t: Title, isOn: IsOn): boolean
	return trackShown(t, isOn) and (record.tiers[t.track] or 0) >= t.tier
end

-- The worn title's key from whatever the save holds, or nil when it is unknown or not owned.
function TitleRules.cleanWorn(raw: unknown, record: AchievementRules.Record, isOn: IsOn): string?
	if type(raw) ~= "string" then
		return nil
	end
	local t = BY_KEY[raw]
	return if t and TitleRules.owns(record, t, isOn) then t.key else nil
end

-- The share title `t` gives when worn.
function TitleRules.wornShare(t: Title): number
	return TitleRules.WORN[t.tier] or TitleRules.OWNED
end

-- Every owned title's perk added up, the worn one at its worn share: { [perk] = share }. PerkRules caps the totals.
function TitleRules.perks(
	record: AchievementRules.Record,
	worn: string?,
	isOn: IsOn
): { [string]: number }
	local out: { [string]: number } = {}
	for _, t in TitleRules.TITLES do
		if TitleRules.owns(record, t, isOn) then
			local share = if t.key == worn then TitleRules.wornShare(t) else TitleRules.OWNED
			out[t.perk] = (out[t.perk] or 0) + share
		end
	end
	return out
end

-- The card's list, as the server sends it.
export type Entry = {
	key: string,
	name: string,
	icon: string, -- the perk's picture
	color: string,
	trackIcon: string, -- the track's picture, shown faded on a locked title
	tier: number,
	owned: boolean,
	worn: boolean,
	owns: number, -- percent while owned
	wears: number, -- percent while worn
}

local function percent(share: number): number
	return math.floor(share * 100 + 0.5)
end

function TitleRules.entries(record: AchievementRules.Record, worn: string?, isOn: IsOn): { Entry }
	local out: { Entry } = {}
	for _, t in TitleRules.TITLES do
		if trackShown(t, isOn) then
			local track = AchievementRules.get(t.track) :: AchievementRules.Track
			table.insert(out, {
				key = t.key,
				name = t.name,
				icon = TitleRules.PERK_ICON[t.perk] or "Star",
				color = t.color,
				trackIcon = track.icon,
				tier = t.tier,
				owned = TitleRules.owns(record, t, isOn),
				worn = t.key == worn,
				owns = percent(TitleRules.OWNED),
				wears = percent(TitleRules.wornShare(t)),
			})
		end
	end
	return out
end

-- The entries from what the client received: only known titles, the rest from this build's own table.
function TitleRules.cleanEntries(raw: unknown): { Entry }
	local out: { Entry } = {}
	if type(raw) ~= "table" then
		return out
	end
	for _, entry in raw :: { any } do
		if type(entry) == "table" and type(entry.key) == "string" then
			local t = BY_KEY[entry.key]
			local track = if t then AchievementRules.get(t.track) else nil
			if t and track then
				table.insert(out, {
					key = t.key,
					name = t.name,
					icon = TitleRules.PERK_ICON[t.perk] or "Star",
					color = t.color,
					trackIcon = track.icon,
					tier = t.tier,
					owned = entry.owned == true,
					worn = entry.worn == true,
					owns = percent(TitleRules.OWNED),
					wears = percent(TitleRules.wornShare(t)),
				})
			end
		end
	end
	return out
end

return table.freeze(TitleRules)
