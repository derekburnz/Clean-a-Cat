--!strict
-- OpenAllRules: Open all in the Crates window (switch crateOpenAll, issue 4589; Derek 2026-12-25: "consider adding an
-- open all button to the top right of crates so that people can just skip everything and give them a summary of what
-- they got from it"). One tap opens every crate the player holds, pet crates and Decor Crates, up to MAX a tap, each
-- with the very same chances and luck counter as a single open; no roll plays, and one summary lists what came out.
-- It only opens crates already held and never buys one.
-- The server answers OPENED(haul); this module reads that answer and makes the summary's tiles, words and sizes.
-- Pure, so tests/specs/OpenAllRules.spec.luau covers it; OpenAllService holds the remote.
local CatRules = require(script.Parent:WaitForChild("CatRules"))
local ClaimAllRules = require(script.Parent:WaitForChild("ClaimAllRules"))
local CosmeticCrateRules = require(script.Parent:WaitForChild("CosmeticCrateRules"))
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local DecorCrateRules = require(script.Parent:WaitForChild("DecorCrateRules"))
local FirstWallRules = require(script.Parent:WaitForChild("FirstWallRules"))

local OpenAllRules = {}

OpenAllRules.FLAG = "crateOpenAll"
OpenAllRules.REMOTE = "OpenAllCrates" -- () client -> server
OpenAllRules.OPENED = "AllCratesOpened" -- (haul) server -> client
OpenAllRules.MAX = 100 -- crates one tap opens; the rest stay held and the button stays
OpenAllRules.WAIT = 3 -- seconds after which a tap with no answer lets the next one through
OpenAllRules.WORDS = "Open all"

export type PetGot = { kind: string, count: number, fresh: boolean }
export type Haul = {
	opened: number, -- crates opened
	left: number, -- crates still held (over MAX)
	pets: { PetGot }, -- each kind of pet once; `fresh`: none was owned before
	decor: { string }, -- the pieces built
	coins: number, -- from Decor Crates with every piece already built, and looks a Cosmetic Crate has no more of
	looks: { string }?, -- (cosmeticCrates, issue 4743) the looks won from Cosmetic Crates
}

-- Whether the button shows: enough crates held (ClaimAllRules.least: two, or one with claimAllOne on), and a pet owned,
-- so the first crate ever keeps its roll.
function OpenAllRules.shows(held: number, hasPet: boolean, isOn: (flag: string) -> boolean): boolean
	return hasPet and held >= ClaimAllRules.least(isOn)
end

-- The pets that came out, in the order they did, as one entry a kind. `owned`: the kinds owned before.
function OpenAllRules.group(kinds: { string }, owned: { [string]: boolean }): { PetGot }
	local out: { PetGot } = {}
	local at: { [string]: PetGot } = {}
	for _, kind in kinds do
		local entry = at[kind]
		if entry then
			entry.count += 1
		else
			local made: PetGot = { kind = kind, count = 1, fresh = owned[kind] ~= true }
			at[kind] = made
			table.insert(out, made)
		end
	end
	return out
end

local function whole(raw: unknown): number
	return if type(raw) == "number"
			and raw == raw
			and raw > 0
			and raw < math.huge
		then math.floor(raw)
		else 0
end

-- The server's answer read safely, or nil when nothing was opened.
function OpenAllRules.read(raw: unknown): Haul?
	if type(raw) ~= "table" then
		return nil
	end
	local from = raw :: any
	local out: Haul = {
		opened = whole(from.opened),
		left = whole(from.left),
		pets = {},
		decor = {},
		coins = whole(from.coins),
	}
	if type(from.pets) == "table" then
		for _, entry in from.pets do
			if
				type(entry) == "table"
				and type(entry.kind) == "string"
				and CrateRules.rarityOf(entry.kind) ~= nil
				and whole(entry.count) > 0
			then
				table.insert(out.pets, {
					kind = entry.kind,
					count = whole(entry.count),
					fresh = entry.fresh == true,
				})
			end
		end
	end
	if type(from.decor) == "table" then
		for _, id in from.decor do
			if id ~= DecorCrateRules.COINS and DecorCrateRules.isPrize(id) then
				table.insert(out.decor, id)
			end
		end
	end
	local looks: { string } = {}
	if type(from.looks) == "table" then
		for _, id in from.looks do
			if CosmeticCrateRules.lookOf(id) or FirstWallRules.isWall(id) then
				table.insert(looks, id)
			end
		end
	end
	if #looks > 0 then
		out.looks = looks
	end
	if
		out.opened == 0 or (#out.pets == 0 and #out.decor == 0 and #looks == 0 and out.coins == 0)
	then
		return nil
	end
	return out
end

-- "12500" as "12,500".
function OpenAllRules.number(n: number): string
	local text = tostring(math.floor(n))
	local out = string.gsub(string.reverse(text), "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(out), "^,", ""))
end

-- One tile of the summary: a pet's portrait (`pet`) or a picture (`icon`), its name, what it is, how many, new or not.
export type Tile = {
	id: string,
	pet: string?,
	icon: string?,
	name: string,
	rarity: string?,
	word: string?,
	count: number,
	fresh: boolean,
}

-- The summary's tiles: decor and looks first (always new), then the pets, rarest first and new ones before the rest, coins last.
function OpenAllRules.tiles(haul: Haul): { Tile }
	local out: { Tile } = {}
	for _, id in haul.decor do
		local face = DecorCrateRules.face(id)
		table.insert(out, {
			id = id,
			pet = nil,
			icon = face.icon,
			name = face.name,
			rarity = nil,
			word = nil, -- its name takes both lines: "Bubble Wallpaper"
			count = 1,
			fresh = true,
		})
	end
	local looks = table.clone(haul.looks or {} :: { string })
	table.sort(looks, function(a: string, b: string): boolean
		local ra, rb = CosmeticCrateRules.tier(a), CosmeticCrateRules.tier(b)
		return if ra ~= rb then ra > rb else a < b
	end)
	for _, id in looks do
		local face = CosmeticCrateRules.face(id)
		local rarity = CosmeticCrateRules.rarityOf(id)
		table.insert(out, {
			id = id,
			pet = nil,
			icon = face.icon,
			name = face.name,
			rarity = rarity,
			word = rarity,
			count = 1,
			fresh = true,
		})
	end
	local pets = table.clone(haul.pets)
	local function rank(kind: string): number
		return table.find(CatRules.RARITIES, CrateRules.rarityOf(kind) or "") or 0
	end
	table.sort(pets, function(a: PetGot, b: PetGot): boolean
		local ra, rb = rank(a.kind), rank(b.kind)
		if ra ~= rb then
			return ra > rb
		end
		if a.fresh ~= b.fresh then
			return a.fresh
		end
		return a.kind < b.kind
	end)
	for _, got in pets do
		local rarity = CrateRules.rarityOf(got.kind) or "Common"
		table.insert(out, {
			id = got.kind,
			pet = got.kind,
			icon = nil,
			name = got.kind,
			rarity = rarity,
			word = rarity,
			count = got.count,
			fresh = got.fresh,
		})
	end
	if haul.coins > 0 then
		table.insert(out, {
			id = DecorCrateRules.COINS,
			pet = nil,
			icon = "Coins",
			name = OpenAllRules.number(haul.coins),
			rarity = nil,
			word = "Coins",
			count = 1,
			fresh = false,
		})
	end
	return out
end

-- "You got 12 pets, 3 looks and 2 decor!"; coins alone when that is all.
function OpenAllRules.title(haul: Haul): string
	local parts: { string } = {}
	local pets = 0
	for _, got in haul.pets do
		pets += got.count
	end
	if pets > 0 then
		table.insert(parts, `{pets} {if pets == 1 then "pet" else "pets"}`)
	end
	local looks = #(haul.looks or {} :: { string })
	if looks > 0 then
		table.insert(parts, `{looks} {if looks == 1 then "look" else "looks"}`)
	end
	if #haul.decor > 0 then
		table.insert(parts, `{#haul.decor} decor`)
	end
	if #parts == 0 then
		table.insert(parts, `{OpenAllRules.number(haul.coins)} coins`)
	end
	local last = table.remove(parts) :: string
	return `You got {if #parts > 0 then `{table.concat(parts, ", ")} and {last}` else last}!`
end

-- A tile's sizes, design px: the picture, the name's and the word's text.
export type Tier = { wide: number, tall: number, pic: number, name: number, word: number }
export type Fit = { tier: Tier, cols: number, height: number, scrolls: boolean }

OpenAllRules.GAP = 10 -- design px between two tiles
local TIERS: { Tier } = {
	{ wide = 164, tall = 196, pic = 116, name = 26, word = 21 },
	{ wide = 146, tall = 162, pic = 88, name = 23, word = 20 },
	{ wide = 142, tall = 130, pic = 62, name = 20, word = 19 },
	{ wide = 142, tall = 112, pic = 46, name = 19, word = 19 },
}

-- Whether a tile carries a tag ("New!" or "x3"), so the tiles need their line for it.
function OpenAllRules.tagged(tiles: { Tile }): boolean
	for _, tile in tiles do
		if tile.fresh or tile.count > 1 then
			return true
		end
	end
	return false
end

OpenAllRules.SPARE = 8 -- design px of a tile's own spare height its tag line may use

-- The biggest tiles that show all `count` in `roomW` by `roomH` with no scroll, else the smallest, which scroll down.
-- `head`: design px at a tile's top for its tags, over the picture (issue 4652); each tile is taller by it.
function OpenAllRules.fit(roomW: number, roomH: number, count: number, head: number?): Fit
	local gap = OpenAllRules.GAP
	local n = math.max(count, 1)
	local last: Fit? = nil
	local more = math.max(0, (head or 0) - OpenAllRules.SPARE)
	for _, base in TIERS do
		local tier = table.clone(base)
		tier.tall += more
		local cols = math.clamp(math.floor((roomW + gap) / (tier.wide + gap)), 1, n)
		local lines = math.ceil(n / cols)
		local height = lines * tier.tall + (lines - 1) * gap
		local fit = { tier = tier, cols = cols, height = height, scrolls = height > roomH }
		if not fit.scrolls then
			return fit
		end
		last = fit
	end
	return last :: Fit
end

return table.freeze(OpenAllRules)
