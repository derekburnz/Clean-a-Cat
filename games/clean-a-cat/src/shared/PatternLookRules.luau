--!strict
-- PatternLookRules: the patterned wallpapers and their sign skins (switch patternLooks, issue 2997; Derek 2026-12-12:
-- "add more wallpapers/sign skins like the bubble one where its not just a solid color"; spec
-- docs/design/clean-a-cat/features/pattern-looks.md). Behind the switch, off by default.
--   * Four wall looks with a pattern, not one solid colour: Candy stripes, Picnic plaid, Diamonds and Paw prints
--     (ideas from Catch a Cat Cafe's wall styles: cream stripes, picnic stripes, harlequin and paw signs). Each is a
--     spa look worn in the one theme slot (PassWearRules.PATTERN), so one look covers every wall and none mismatch.
--     The pattern is built on the inside walls (WallPatternRules, server Util/SpaInside); the outside walls take the
--     look's colours (ThemeOutsideRules.PALETTES) as every wall look does.
--   * Each is bought once with coins from Looks > Spa decor: a locked tile shows its coin price, a tap buys it and puts
--     it on (PatternLookService). Looks only: no perk, no luck, not counted by CollectionRules, nothing random.
--   * The spa name signs (window sign and gate sign) of a spa wearing a pattern look, or the Bubble wallpaper, show a
--     matching pattern rim round the cream name plate (SIGNS; the sign skin). The server sets the Player attribute
--     SIGN_ATTRIBUTE to the worn look's id; each client draws it (client Spa/SignPattern, SpaSignController).
-- Owned looks are kept in the save's catPass.wear under OWN_KEY as one letter each (CODES), as SignDecorRules keeps
-- its trims, so there is no new save field and an old server keeps the letters as they are (CatPassRules picks keeps
-- any short text). With the switch off a bought look is kept but not shown.
-- (moreWalls, issue 5199; Derek 2026-12-29: "make more wall paper options") Six more, each with a colour of its own so
-- no two read alike: Hearts, Clouds, Daisies, Checkers, Fish and Rainbow stripes. A look with a `flag` is sold only while
-- that switch is on (`sold`); one a player has stays theirs to wear.
-- Pure, so tests/specs/PatternLookRules.spec.luau covers it.

local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))

local PatternLookRules = {}

PatternLookRules.FLAG = "patternLooks"
PatternLookRules.MORE_FLAG = "moreWalls"
PatternLookRules.REMOTE = "RequestPatternLook" -- client to server: (id: one of IDS) buy it with coins and put it on
PatternLookRules.OWN_KEY = "patOwn" -- in catPass.wear: the codes of the looks bought, in IDS order
PatternLookRules.SIGN_ATTRIBUTE = "SpaSignPattern" -- Player attribute: the worn look's SIGNS key, nil for none
PatternLookRules.BUY_KIND = "patternBuy" -- a Looks tile's ask kind: a tap on a locked pattern tile buys it
PatternLookRules.COIN_ICON = "Coins" -- a locked tile's "where from" picture

export type Look = {
	id: string,
	name: string, -- the tile's name (PassWearRules.NAMES)
	price: number, -- coins
	code: string, -- one letter in OWN_KEY
	flag: string?, -- the switch that sells it, besides FLAG
}

local function look(id: string, name: string, price: number, code: string, flag: string?): Look
	return table.freeze({ id = id, name = name, price = price, code = code, flag = flag }) :: any
end
local MORE = PatternLookRules.MORE_FLAG

-- In the Looks window's order: cheapest first, so the first one is a near goal.
PatternLookRules.LOOKS = table.freeze({
	look("CandyStripes", "Candy stripes", 1000, "S"),
	look("PicnicPlaid", "Picnic plaid", 1500, "P"),
	look("Hearts", "Heart wallpaper", 1500, "H", MORE),
	look("Clouds", "Cloud wallpaper", 2000, "L", MORE),
	look("Daisies", "Daisy wallpaper", 2000, "Y", MORE),
	look("Diamonds", "Diamond wallpaper", 2500, "D"),
	look("Checkers", "Grape checkers", 3000, "C", MORE),
	look("PawPrints", "Paw print wallpaper", 4000, "W"),
	look("Fish", "Fish wallpaper", 5000, "F", MORE),
	look("RainbowStripes", "Rainbow stripes", 6000, "R", MORE),
}) :: { Look }

local ids: { string } = {}
local byId: { [string]: Look } = {}
for _, entry in PatternLookRules.LOOKS do
	table.insert(ids, entry.id)
	byId[entry.id] = entry
end
PatternLookRules.IDS = table.freeze(ids) :: { string }

-- What the sign rim shows for a worn look: its paper (the rim's ground), its ink (the pattern) and the pattern's kind
-- (SignPattern draws "stripes", "plaid", "diamonds", "paws", "bubbles" or one of moreWalls' six). The Bubble
-- wallpaper's sign skin too.
export type Sign = { kind: string, paper: Color3, ink: Color3, ink2: Color3 }
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
PatternLookRules.SIGNS = table.freeze({
	CandyStripes = table.freeze({
		kind = "stripes",
		paper = rgb(255, 238, 243),
		ink = rgb(255, 150, 180),
		ink2 = rgb(255, 150, 180),
	}),
	PicnicPlaid = table.freeze({
		kind = "plaid",
		paper = rgb(236, 248, 241),
		ink = rgb(140, 214, 184),
		ink2 = rgb(96, 186, 150),
	}),
	Diamonds = table.freeze({
		kind = "diamonds",
		paper = rgb(240, 233, 252),
		ink = rgb(186, 164, 228),
		ink2 = rgb(255, 205, 120),
	}),
	PawPrints = table.freeze({
		kind = "paws",
		paper = rgb(255, 243, 226),
		ink = rgb(232, 118, 152),
		ink2 = rgb(232, 118, 152),
	}),
	-- (moreWalls, issue 5199)
	Hearts = table.freeze({
		kind = "hearts",
		paper = rgb(255, 224, 232),
		ink = rgb(232, 72, 108),
		ink2 = rgb(255, 140, 170),
	}),
	Clouds = table.freeze({
		kind = "clouds",
		paper = rgb(134, 200, 246),
		ink = rgb(255, 255, 255),
		ink2 = rgb(255, 255, 255),
	}),
	Daisies = table.freeze({
		kind = "daisies",
		paper = rgb(255, 206, 110),
		ink = rgb(255, 255, 255),
		ink2 = rgb(244, 140, 60),
	}),
	Checkers = table.freeze({
		kind = "checks",
		paper = rgb(255, 249, 242),
		ink = rgb(150, 112, 214),
		ink2 = rgb(150, 112, 214),
	}),
	Fish = table.freeze({
		kind = "fish",
		paper = rgb(98, 206, 200),
		ink = rgb(255, 138, 92),
		ink2 = rgb(255, 206, 110),
	}),
	RainbowStripes = table.freeze({
		kind = "rainbow",
		paper = rgb(255, 249, 242),
		ink = rgb(244, 104, 118),
		ink2 = rgb(94, 176, 240),
	}),
	BubbleWallpaper = table.freeze({
		kind = "bubbles",
		paper = rgb(194, 227, 244),
		ink = rgb(255, 179, 199),
		ink2 = rgb(255, 249, 242),
	}),
}) :: { [string]: Sign }

-- (moreWalls) Rainbow stripes' colours in turn, on the walls (WallPatternRules) and round the sign.
PatternLookRules.RAINBOW = table.freeze({
	rgb(244, 104, 118),
	rgb(255, 166, 92),
	rgb(255, 206, 110),
	rgb(120, 206, 140),
	rgb(94, 176, 240),
	rgb(168, 134, 226),
}) :: { Color3 }

-- (frontLooks, issue 3033; Derek 2026-12-13: "show the sign outside (style changing also)") The solid wall looks'
-- sign skins: the look's wall colour round the name plate with a row of marquee dots in its trim colour ("dots"),
-- so every wall look restyles the sign, not only the pattern looks. Set by the server only while frontLooks is on.
PatternLookRules.FRONT_FLAG = "frontLooks"
PatternLookRules.FRONT_SIGNS = table.freeze({
	Mint = table.freeze({
		kind = "dots",
		paper = rgb(168, 230, 207),
		ink = rgb(255, 249, 242),
		ink2 = rgb(255, 179, 199),
	}),
	Peach = table.freeze({
		kind = "dots",
		paper = rgb(246, 196, 156),
		ink = rgb(255, 249, 242),
		ink2 = rgb(232, 118, 152),
	}),
	Lilac = table.freeze({
		kind = "dots",
		paper = rgb(201, 184, 232),
		ink = rgb(255, 249, 242),
		ink2 = rgb(148, 121, 190),
	}),
	Disco = table.freeze({
		kind = "dots",
		paper = rgb(31, 42, 68),
		ink = rgb(255, 107, 129),
		ink2 = rgb(255, 214, 140),
	}),
	Royal = table.freeze({
		kind = "dots",
		paper = rgb(142, 42, 74),
		ink = rgb(242, 193, 78),
		ink2 = rgb(255, 249, 242),
	}),
	-- CatPass season 2 (issue 4769)
	Moonbeam = table.freeze({
		kind = "dots",
		paper = rgb(255, 206, 110),
		ink = rgb(255, 249, 242),
		ink2 = rgb(143, 211, 254),
	}),
	Rainbow = table.freeze({
		kind = "dots",
		paper = rgb(150, 212, 246),
		ink = rgb(255, 249, 242),
		ink2 = rgb(255, 150, 180),
	}),
	StarryNight = table.freeze({
		kind = "dots",
		paper = rgb(150, 140, 220),
		ink = rgb(255, 249, 242),
		ink2 = rgb(255, 226, 140),
	}),
}) :: { [string]: Sign }

-- How many of the looks `coins` buy: it changes exactly when a price turns from too dear to affordable or back, so a
-- window redraws on it and not on every coin earned (shortEvery, issue 4017).
function PatternLookRules.within(coins: unknown): number
	local n = 0
	for _, entry in PatternLookRules.LOOKS do
		if type(coins) == "number" and coins >= entry.price then
			n += 1
		end
	end
	return n
end

-- The look `id`, or nil for anything that is not one.
function PatternLookRules.get(id: unknown): Look?
	if type(id) ~= "string" then
		return nil
	end
	return byId[id]
end

-- Whether look `id` is for sale: a look with a switch of its own only while that is on. `isOn` is for tests.
function PatternLookRules.sold(id: unknown, isOn: ((flag: string) -> boolean)?): boolean
	local entry = PatternLookRules.get(id)
	if entry == nil then
		return false
	end
	return entry.flag == nil or (isOn or LiveFlags.isOn)(entry.flag)
end

-- The sign skin of the worn look `item`, or nil (a solid colour look, nothing worn, or anything else).
function PatternLookRules.sign(item: unknown): Sign?
	if type(item) ~= "string" then
		return nil
	end
	return PatternLookRules.SIGNS[item]
end

-- (frontLooks, issue 3033) The sign skin of `item` from either list: the pattern skins, or with `front` the solid
-- looks' too. The server picks which key it sets; a client draws whichever key it is given.
function PatternLookRules.anySign(item: unknown, front: boolean): Sign?
	if type(item) ~= "string" then
		return nil
	end
	local found: Sign? = PatternLookRules.SIGNS[item]
	if found == nil and front then
		found = PatternLookRules.FRONT_SIGNS[item]
	end
	return found
end

-- The ids of the looks bought, from the save's wear table (anything that is not a table: none). Unknown letters
-- (a later look an older server does not know) are skipped here and kept in the save by `give`.
function PatternLookRules.owned(wear: unknown): { string }
	local out: { string } = {}
	if type(wear) ~= "table" then
		return out
	end
	local codes: unknown = (wear :: { [any]: any })[PatternLookRules.OWN_KEY]
	if type(codes) ~= "string" then
		return out
	end
	for _, entry in PatternLookRules.LOOKS do
		if string.find(codes :: string, entry.code, 1, true) then
			table.insert(out, entry.id)
		end
	end
	return out
end

-- Whether the wear table holds look `id`.
function PatternLookRules.owns(wear: unknown, id: string): boolean
	return table.find(PatternLookRules.owned(wear), id) ~= nil
end

-- Records look `id` as bought in `wear` (the save's own catPass.wear). False when `id` is not a look or is owned
-- already, so a second buy never takes coins twice. Letters already there, known or not, are kept.
function PatternLookRules.give(wear: { [string]: string }, id: string): boolean
	local entry = byId[id]
	if entry == nil then
		return false
	end
	local codes = wear[PatternLookRules.OWN_KEY]
	local have: string = if type(codes) == "string" then codes else ""
	if string.find(have, entry.code, 1, true) then
		return false
	end
	wear[PatternLookRules.OWN_KEY] = have .. entry.code
	return true
end

-- Whether a player with `coins` may buy look `id` with the wear table `wear`: nil when they may, else a short
-- reason for the notice.
function PatternLookRules.canBuy(wear: unknown, coins: unknown, id: string): string?
	local entry = byId[id]
	if entry == nil then
		return "Can't buy that"
	end
	if PatternLookRules.owns(wear, id) then
		return "You have it already"
	end
	local have = if type(coins) == "number" then coins else 0
	if not (have >= entry.price) then
		return `{entry.price - math.max(have, 0)} more coins for the {entry.name}`
	end
	return nil
end

return PatternLookRules
