--!strict
-- CatRules: the ten cats customers bring, how likely each rarity is, what each cat needs and what it pays.
-- Pure, so tests/specs/CatRules.spec.luau covers it. The server rolls from these tables and the chance board
-- (#33) shows the same tables, so a shown chance is always the real one. Numbers are draft tuning from the
-- first session plan (gdd-draft.md); Design-Agent owns them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
local WashDraft = require(script.Parent:WaitForChild("WashDraft"))

local CatRules = {}

export type Rarity = string -- one of RARITIES
export type Need = string -- "mud", "tangles", "wet", "smell" or "claws": a key of NEED_STATION

CatRules.RARITIES =
	table.freeze({ "Common", "Uncommon", "Rare", "Epic", "Legendary" }) :: { Rarity }

-- Percent per rarity for a new spa (star tier 1); sums to 100. Nothing paid changes these.
CatRules.CHANCES = table.freeze({
	Common = 60,
	Uncommon = 25,
	Rare = 11,
	Epic = 3.5,
	Legendary = 0.5,
}) :: { [string]: number }

-- Star tiers: a spa with more stars gets rarer customers. A tier starts at `stars`; each tier's chances sum to
-- 100 and no rarer chance ever goes down from one tier to the next. Stars come only from customers, so nothing
-- paid moves a spa up a tier.
export type Tier = { stars: number, chances: { [string]: number } }
CatRules.TIERS = table.freeze({
	table.freeze({ stars = 0, chances = CatRules.CHANCES }),
	table.freeze({
		stars = 15,
		chances = table.freeze({ Common = 54, Uncommon = 27, Rare = 13, Epic = 5, Legendary = 1 }),
	}),
	table.freeze({
		stars = 40,
		chances = table.freeze({ Common = 47, Uncommon = 28, Rare = 16, Epic = 7, Legendary = 2 }),
	}),
}) :: { Tier }
-- (switch rareMore, issue 1721 part C, was 1728) Derek on 2026-12-04 asked for rarer cats more often, and on
-- 2026-12-06, after playing dev: "buff the rates of legendary cats coming to shop slightly it seems like they don't
-- exist". Derek's answer on the decisions page, 2026-12-06: a Legendary visits 3 in 100. So the first tier is 48.5,
-- 28, 15, 5.5 and 3: a Rare or better is about 1 cat in 4.3, was 1 in 6.7, and a Legendary 1 in 33, was 1 in 200.
-- The later tiers get the same lift (11.5 off Common: 3 to Uncommon, 4 to Rare, 2 to Epic, 2.5 to Legendary), so no
-- rarer chance goes down from one tier to the next. The stars a tier starts at do
-- not change. Nothing paid changes these either.
-- The name is RARE_MORE_FLAG, not MORE_FLAG: that one is moreCats' below, and a second assignment to one name made
-- these tables follow the moreCats switch until it was caught on 2026-12-06 (the spec now checks both names).
CatRules.RARE_MORE_FLAG = "rareMore"
CatRules.MORE_TIERS = table.freeze({
	table.freeze({
		stars = 0,
		chances = table.freeze({
			Common = 48.5,
			Uncommon = 28,
			Rare = 15,
			Epic = 5.5,
			Legendary = 3,
		}),
	}),
	table.freeze({
		stars = 15,
		chances = table.freeze({
			Common = 42.5,
			Uncommon = 30,
			Rare = 17,
			Epic = 7,
			Legendary = 3.5,
		}),
	}),
	table.freeze({
		stars = 40,
		chances = table.freeze({
			Common = 35.5,
			Uncommon = 31,
			Rare = 20,
			Epic = 9,
			Legendary = 4.5,
		}),
	}),
}) :: { Tier }
-- (switch payBalance, issue 2620) Derek on 2026-12-09, after playing dev: customers feel "almost always
-- common/uncommons", so he wants "more variety of rarity cats". With rareMore a new spa still sends Common or Uncommon
-- 76.5 times in 100. These tables make that 66 at a new spa, 61 and 55 at the later tiers, with a Legendary 5, 6 and
-- 7 in 100 (was 3, 3.5 and 4.5). Every rarer chance is at least the step before's, and the Rare or better share is
-- above rareMore's at every step. The switch wins over rareMore; the stars a tier starts at do not change. Nothing
-- paid changes these. Pay comes down for the rarer cats at the same time (BALANCED_PAY), so the coins an hour stay
-- about where they were.
CatRules.BALANCE_FLAG = "payBalance"
CatRules.MIX_TIERS = table.freeze({
	table.freeze({
		stars = 0,
		chances = table.freeze({ Common = 36, Uncommon = 30, Rare = 20, Epic = 9, Legendary = 5 }),
	}),
	table.freeze({
		stars = 15,
		chances = table.freeze({ Common = 31, Uncommon = 30, Rare = 22, Epic = 11, Legendary = 6 }),
	}),
	table.freeze({
		stars = 40,
		chances = table.freeze({ Common = 25, Uncommon = 30, Rare = 25, Epic = 13, Legendary = 7 }),
	}),
}) :: { Tier }
-- (switch legendLess, issue 3400) Derek on 2026-12-16: "make legendary cats just a little more rare its too easy to
-- get". On top of payBalance (it does nothing without it) a Legendary visits 3.5, 4 and 5 in 100 at the three tiers
-- (was 5, 6 and 7, about 30 percent fewer); the share goes to Rare, so Common, Uncommon and Epic stay as they were.
-- Every rarer chance is still at least the step before's. Nothing paid changes these, and no crate changes.
CatRules.LEGEND_LESS_FLAG = "legendLess"
CatRules.LESS_TIERS = table.freeze({
	table.freeze({
		stars = 0,
		chances = table.freeze({
			Common = 36,
			Uncommon = 30,
			Rare = 21.5,
			Epic = 9,
			Legendary = 3.5,
		}),
	}),
	table.freeze({
		stars = 15,
		chances = table.freeze({ Common = 31, Uncommon = 30, Rare = 24, Epic = 11, Legendary = 4 }),
	}),
	table.freeze({
		stars = 40,
		chances = table.freeze({ Common = 25, Uncommon = 30, Rare = 27, Epic = 13, Legendary = 5 }),
	}),
}) :: { Tier }
-- (switch spaRarer, issue 5218) Derek on 2026-12-29: "make that actually true with each spa tier more rare cats common
-- more often". Spa Level 1 keeps LESS_TIERS' chances; at every star step Spa Level 2 takes 7 off Common and Spa Level
-- 3 takes 12, for Rare, Epic and Legendary. At a new spa's stars a Legendary visits 3.5, 5 and 7 in 100 at the three
-- levels, so twice as often at Level 3. The Rare or better share stays under RUSH_CAP, so Lucky Day still adds to it.
-- Works on top of payBalance and legendLess (SpaRarerRules.tier); a level costs coins, never Robux.
CatRules.LEVEL2_TIERS = table.freeze({
	table.freeze({
		stars = 0,
		chances = table.freeze({ Common = 29, Uncommon = 30, Rare = 24, Epic = 12, Legendary = 5 }),
	}),
	table.freeze({
		stars = 15,
		chances = table.freeze({
			Common = 24,
			Uncommon = 30,
			Rare = 26.5,
			Epic = 14,
			Legendary = 5.5,
		}),
	}),
	table.freeze({
		stars = 40,
		chances = table.freeze({
			Common = 18,
			Uncommon = 30,
			Rare = 29.5,
			Epic = 16,
			Legendary = 6.5,
		}),
	}),
}) :: { Tier }
CatRules.LEVEL3_TIERS = table.freeze({
	table.freeze({
		stars = 0,
		chances = table.freeze({
			Common = 24,
			Uncommon = 30,
			Rare = 24.5,
			Epic = 14.5,
			Legendary = 7,
		}),
	}),
	table.freeze({
		stars = 15,
		chances = table.freeze({
			Common = 19,
			Uncommon = 30,
			Rare = 27,
			Epic = 16.5,
			Legendary = 7.5,
		}),
	}),
	table.freeze({
		stars = 40,
		chances = table.freeze({
			Common = 13,
			Uncommon = 30,
			Rare = 30,
			Epic = 18.5,
			Legendary = 8.5,
		}),
	}),
}) :: { Tier }
-- A tier number says which table it is from: 1 to #TIERS is TIERS, and the same step of the next table in TABLES is
-- #TIERS higher (MORE_TIERS, then payBalance's MIX_TIERS, legendLess's LESS_TIERS, and spaRarer's two).
CatRules.TABLES = table.freeze({
	CatRules.TIERS,
	CatRules.MORE_TIERS,
	CatRules.MIX_TIERS,
	CatRules.LESS_TIERS,
	CatRules.LEVEL2_TIERS,
	CatRules.LEVEL3_TIERS,
}) :: { { Tier } }
-- The server works it out once (tierFor with the switches) and the board, the Index, the line and the rolls all read
-- that one number, so a shown chance is the rolled one whichever way the switch stands.
CatRules.TIER_ATTRIBUTE = "ChanceTier" -- Player attribute the server sets, so the board shows the player's tier
-- (switch doorSign) Player attribute the server sets to the share the built Spa Sign moves one rarity up
-- (BuildRules.catalogueRarer), so the board, the Index and the line show the chances the rolls use; nil with none.
CatRules.RARER_ATTRIBUTE = "RarerShare"
-- The wash's grade is the stars it earns (switch gradeStars, issue 868). The owner on 2026-11-26, of the recap's
-- "+1 star" over "Quick wash, 3 stars": "it should be +3 stars if I got a 3 star". A customer gives the wash's 1 to 3
-- stars plus its rarity's extra (gradeStars), so a spa earns about three times the stars; the tiers start three times
-- higher (STAR_SCALE) and still come at about the 15th and 40th customer.
CatRules.GRADE_STARS_FLAG = "gradeStars"
CatRules.STAR_SCALE = 3

-- The cats, by rarity; each name matches Model-Agent's ReplicatedStorage.Assets.CleanACat_Cat_<Name>... models.
CatRules.ROSTER = table.freeze({
	Common = table.freeze({ "Cotton", "Inky", "Muffin", "Smudge" }),
	Uncommon = table.freeze({ "Patches", "Tux" }),
	Rare = table.freeze({ "Marble", "Toffee" }),
	Epic = table.freeze({ "LilacCloud" }),
	Legendary = table.freeze({ "Starcoat" }),
}) :: { [string]: { string } }

-- (switch moreCats, issue 1274) Model-Agent's 20 new cats, for 30 in the Index: Common 9, Uncommon 7, Rare 6, Epic 5,
-- Legendary 3. The odds stay per rarity, so the chance board's percents do not change. They join the line, the board
-- and the Index only while the switch is on and every one of their dirty models is in ReplicatedStorage.Assets, so a
-- cat with no model is never rolled or shown.
CatRules.MORE_FLAG = "moreCats"
CatRules.MORE_ROSTER = table.freeze({
	Common = table.freeze({ "Biscuit", "Pepper", "Pumpkin", "Misty", "Acorn" }),
	Uncommon = table.freeze({ "Domino", "Latte", "Bramble", "Peaches", "Smoky" }),
	Rare = table.freeze({ "Mossy", "Sprinkles", "Bluebell", "Copper" }),
	Epic = table.freeze({ "Aurora", "Mocha", "Tigerlily", "Seafoam" }),
	Legendary = table.freeze({ "Sunbeam", "Cosmo" }),
}) :: { [string]: { string } }

-- (switch newCoats, issues 1770 and 1887) Model-Agent's eight coats drawn from ideas Derek pointed at on 2026-12-04
-- ("look through some of the cooler cats ... mainly look through epic +"): five Epic and three Legendary, names and
-- rarities Design's (2026-12-06, cats.NEW_COATS). The odds stay per rarity, so the chance board's percents do not
-- change: an Epic customer is one of more Epic cats. They join the line, the board and the Index only while the
-- switch is on and their dirty models are in, as moreCats' do.
CatRules.NEW_FLAG = "newCoats"
CatRules.NEW_ROSTER = table.freeze({
	Epic = table.freeze({ "Splash", "Toadstool", "Maple", "Peppermint", "Firefly" }),
	Legendary = table.freeze({ "HarvestMoon", "Pharaoh", "Wisp" }),
}) :: { [string]: { string } }

-- (switch catVariants, issue 1887) Derek on dev, 2026-12-06: "try to have at least 24 cat variants for common,
-- uncommon and rare, and 12 for epic, legendary, and 12 for special". Model-Agent's 60 cats (PR 1917) to Design-Agent's
-- names and rarities: with moreCats and newCoats on as well the line has 24, 24, 24, 12 and 12, and the special
-- visitors 12 (VARIANT_SPECIALS). The odds stay per rarity, so the chance board's percents do not change; only the
-- Index totals and its milestone numbers grow. They join only while the switch is on and their dirty models are in.
CatRules.VARIANT_FLAG = "catVariants"
CatRules.VARIANT_ROSTER = table.freeze({
	Common = table.freeze({
		"Oatmeal",
		"Dusty",
		"Marshmallow",
		"Cocoa",
		"Freckle",
		"Noodle",
		"Button",
		"Mittens",
		"Sooty",
		"Ginger",
		"Pickle",
		"Waffle",
		"Bean",
		"Socks",
		"Pebble",
	}),
	Uncommon = table.freeze({
		"Caramel",
		"Zigzag",
		"Hazel",
		"Checkers",
		"Sandy",
		"Bandit",
		"Cinnamon",
		"Ripple",
		"Honeycomb",
		"Stormy",
		"Butterscotch",
		"Fudge",
		"Dapple",
		"Truffle",
		"Nutmeg",
		"Saffron",
		"Marmalade",
	}),
	Rare = table.freeze({
		"Blueberry",
		"Lavender",
		"Mintleaf",
		"Rosebud",
		"Frosty",
		"Coral",
		"Sapphire",
		"Amber",
		"Plum",
		"Seashell",
		"Jellybean",
		"Cherry",
		"Snowdrop",
		"Peacock",
		"Lemondrop",
		"Bubblegum",
		"Opal",
		"Sorbet",
	}),
	Epic = table.freeze({ "Galaxy", "Candyfloss" }),
	Legendary = table.freeze({ "Comet", "Glacier", "Ember", "Rainbow", "Thunder", "Lullaby" }),
}) :: { [string]: { string } }
CatRules.VARIANT_SPECIALS = table.freeze({ "Clockwork", "Lantern" }) :: { string }

-- ROSTER with `layers` added in order, rarity by rarity.
local function joined(layers: { { [string]: { string } } }): { [string]: { string } }
	local all: { [string]: { string } } = {}
	for rarity, names in CatRules.ROSTER do
		local list = table.clone(names)
		for _, layer in layers do
			local more: { string } = layer[rarity] or {}
			for _, name in more do
				table.insert(list, name)
			end
		end
		all[rarity] = table.freeze(list)
	end
	return table.freeze(all)
end
-- every cat a line can bring
local EVERY_ROSTER = joined({ CatRules.MORE_ROSTER, CatRules.NEW_ROSTER, CatRules.VARIANT_ROSTER })
local rosters: { [string]: { [string]: { string } } } = {} -- by which layers are in ("mnv")

-- The roster with moreCats' cats (`more`), newCoats' (`new`) and catVariants' (`variants`), or without. Pure; each
-- answer is one frozen table, the same one for the same switches.
function CatRules.rosterFor(
	more: boolean,
	new: boolean?,
	variants: boolean?
): { [string]: { string } }
	local key = (if more then "m" else "")
		.. (if new == true then "n" else "")
		.. (if variants == true then "v" else "")
	if key == "" then
		return CatRules.ROSTER
	end
	local found = rosters[key]
	if found == nil then
		local layers: { { [string]: { string } } } = {}
		if more then
			table.insert(layers, CatRules.MORE_ROSTER)
		end
		if new == true then
			table.insert(layers, CatRules.NEW_ROSTER)
		end
		if variants == true then
			table.insert(layers, CatRules.VARIANT_ROSTER)
		end
		found = joined(layers)
		rosters[key] = found
	end
	return found
end

local ready: { [string]: boolean } = {} -- by switch: that roster's dirty models were all seen in Assets
-- Are all the dirty models of `roster`'s cats in ReplicatedStorage.Assets? Looked up until true, then kept under `key`.
local function modelsIn(key: string, roster: { [string]: { string } }): boolean
	if ready[key] then
		return true
	end
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if assets == nil then
		return false
	end
	-- (switch catStash, issue 1329) the server holds these cats' models in ServerStorage and brings each back
	-- before it is used (AssetStashService), so their being missing from Assets is expected
	if assets:GetAttribute("AssetStash") == true then
		return true
	end
	for _, names in roster do
		for _, name in names do
			if assets:FindFirstChild(`CleanACat_Cat_{name}_Dirty`) == nil then
				return false
			end
		end
	end
	ready[key] = true
	return true
end

-- The roster in play now: with moreCats' cats and newCoats' while each one's switch is on and its models are in.
function CatRules.roster(): { [string]: { string } }
	return CatRules.rosterFor(
		LiveFlags.isOn(CatRules.MORE_FLAG) and modelsIn(CatRules.MORE_FLAG, CatRules.MORE_ROSTER),
		LiveFlags.isOn(CatRules.NEW_FLAG) and modelsIn(CatRules.NEW_FLAG, CatRules.NEW_ROSTER),
		LiveFlags.isOn(CatRules.VARIANT_FLAG)
			and modelsIn(CatRules.VARIANT_FLAG, CatRules.VARIANT_ROSTER)
	)
end

-- The special visitors' cats (issue 510, switch specialVisitors): never rolled for the line and never in the main Cat
-- Index; a special visitor brings one now and then, and only the player can wash it. Their rarity is SPECIAL, which is
-- not one of RARITIES (so the rolls, the chance board and the index never see it) but is in ALL_RARITIES, rarest.
CatRules.SPECIAL = "Special"
-- Phoenix, Moonstag, Djinn and WhiteTiger ("White Tiger") joined with Model-Agent's PR 705 (issue 527).
CatRules.SPECIAL_CATS = table.freeze({
	"Bathtile",
	"Sherbet",
	"Stardust",
	"Rosette",
	"Prism",
	"Jade",
	"Phoenix",
	"Moonstag",
	"Djinn",
	"WhiteTiger",
}) :: { string }
-- Every special cat there is, catVariants' two last: a name on it is a special cat whichever way the switch stands.
local EVERY_SPECIAL: { string } = table.clone(CatRules.SPECIAL_CATS)
for _, name in CatRules.VARIANT_SPECIALS do
	table.insert(EVERY_SPECIAL, name)
end
table.freeze(EVERY_SPECIAL)

-- The special cats with catVariants' two (`variants`), or without. Pure.
function CatRules.specialsFor(variants: boolean?): { string }
	return if variants == true then EVERY_SPECIAL else CatRules.SPECIAL_CATS
end

-- The special cats in play now: a visitor brings one of these, and the Index's Special page and the VIP Room count
-- these. catVariants' two join while the switch is on and their models are in.
function CatRules.specialCats(): { string }
	return CatRules.specialsFor(
		LiveFlags.isOn(CatRules.VARIANT_FLAG)
			and modelsIn(
				CatRules.VARIANT_FLAG .. "Special",
				{ Special = CatRules.VARIANT_SPECIALS }
			)
	)
end

CatRules.ALL_RARITIES =
	table.freeze({ "Common", "Uncommon", "Rare", "Epic", "Legendary", "Special" }) :: { Rarity }

export type Pay = { coins: number, tip: number, stars: number }

-- What a customer pays when the cat goes back clean: coins, a tip for a clean job and stars for the spa.
CatRules.PAY = table.freeze({
	Common = table.freeze({ coins = 10, tip = 2, stars = 1 }),
	Uncommon = table.freeze({ coins = 15, tip = 3, stars = 1 }),
	Rare = table.freeze({ coins = 25, tip = 5, stars = 2 }),
	Epic = table.freeze({ coins = 40, tip = 8, stars = 3 }),
	Legendary = table.freeze({ coins = 80, tip = 15, stars = 5 }),
	Special = table.freeze({ coins = 120, tip = 20, stars = 5 }), -- tuning pay.base.Special and pay.tip
}) :: { [string]: Pay }

-- (switch payBalance, issue 2620) Derek on 2026-12-09: a normal cat "will give like 200 and then special just boom 2k
-- and everything else feels useless tune it down a bit". A special visitor's cat is always dirt level 4 (x2), so at
-- 120 its wash line was about 19 times a Common's (240 + 20 tip against about 12 + 2); with the flat parts every card
-- has (bow, built stations) that read about 10 times on the card. At 55 it is about 5 times a Common and a bit over a
-- Legendary. Rare, Epic and Legendary come down too, as payBalance sends more of them (MIX_TIERS): the average cat at
-- a new spa pays about what it did, and an 11 minute stretch with one special visitor pays about 4% less. Stars do
-- not change.
CatRules.BALANCED_PAY = table.freeze({
	Common = table.freeze({ coins = 10, tip = 2, stars = 1 }),
	Uncommon = table.freeze({ coins = 15, tip = 3, stars = 1 }),
	Rare = table.freeze({ coins = 24, tip = 5, stars = 2 }),
	Epic = table.freeze({ coins = 35, tip = 7, stars = 3 }),
	Legendary = table.freeze({ coins = 50, tip = 10, stars = 5 }),
	Special = table.freeze({ coins = 55, tip = 11, stars = 5 }),
}) :: { [string]: Pay }

-- Station that each need takes; a need whose station is not built shows locked.
CatRules.NEED_STATION = table.freeze({
	mud = "Tub",
	tangles = "Brush",
	wet = "Dryer",
	smell = "BubbleBath", -- WashDraft, switch bubbleBath (#267)
	claws = "Pawdicure", -- WashDraft, switch pawdicure (#267)
}) :: { [string]: string }

-- The needs a cat may bring on top of its rarity's, in the order the wash does them: rolled per customer.
CatRules.LATER_NEEDS = table.freeze({ "smell", "claws" }) :: { Need }

CatRules.STARTING_STATIONS = table.freeze({ Tub = true, Brush = true }) :: { [string]: boolean }

-- The dirt levels' switch (DirtRules): with it on, every later step is in the wash from the start, with no station to
-- build first (the owner's `steps` pick, 2026-11-25). Here, not in DirtRules, because DirtRules needs this module.
CatRules.DIRT_FLAG = "dirtLevels"

-- Whether the later need `need` is in the game: a need with no switch always is; a later need is while its station's
-- switch or the dirt levels' switch is on.
function CatRules.needOn(need: Need, isOn: (flag: string) -> boolean): boolean
	local flag = WashDraft.NEED_FLAG[need]
	return flag == nil or isOn(flag) or isOn(CatRules.DIRT_FLAG)
end

-- The rarity of `name`, or nil for a name not on the roster. A special visitor's cat is SPECIAL.
function CatRules.rarityOf(name: string): Rarity?
	for _, rarity in CatRules.RARITIES do
		if table.find(EVERY_ROSTER[rarity], name) then -- a new cat keeps its rarity with its switch off
			return rarity
		end
	end
	if table.find(EVERY_SPECIAL, name) then
		return CatRules.SPECIAL
	end
	return nil
end

-- How a cat's name reads to the player: the roster's one-word ids with a space before each inner capital, so
-- "LilacCloud" reads "Lilac Cloud". Names stay 11 letters or fewer on a card (issue 524).
function CatRules.displayName(name: string): string
	return (string.gsub(name, "(%l)(%u)", "%1 %2"))
end

-- Whether `name` is a special visitor's cat.
function CatRules.isSpecial(name: string): boolean
	return table.find(EVERY_SPECIAL, name) ~= nil
end

-- How rare `rarity` is, 1 for Common up to SPECIAL; nil for anything else.
function CatRules.rank(rarity: string): number?
	return table.find(CatRules.ALL_RARITIES, rarity)
end

-- How many times the tier thresholds are multiplied: STAR_SCALE with the switch gradeStars on, else 1.
function CatRules.starScale(isOn: ((flag: string) -> boolean)?): number
	return if isOn ~= nil and isOn(CatRules.GRADE_STARS_FLAG) then CatRules.STAR_SCALE else 1
end

-- The stars a customer gives for a wash graded `grade` (1 to 3) when its rarity gives `rarityStars` (CatRules.PAY):
-- the grade, plus the rarity's stars over a Common's 1. A missing or odd grade gives the rarity's stars.
function CatRules.gradeStars(rarityStars: number, grade: number?): number
	if type(grade) ~= "number" or grade ~= grade or grade % 1 ~= 0 or grade < 1 or grade > 3 then
		return rarityStars
	end
	return grade + math.max(rarityStars - 1, 0)
end

-- The star tier (an index into TIERS) for a spa with `stars` stars; the thresholds times starScale(isOn). `level` is
-- the Spa Level whose chances count (spaRarer: SpaRarerRules.tier gives it), 1 when nil.
function CatRules.tierFor(
	stars: number,
	isOn: ((flag: string) -> boolean)?,
	level: number?
): number
	local tier = 1
	local scale = CatRules.starScale(isOn)
	for index, entry in CatRules.TIERS do
		if stars >= entry.stars * scale then
			tier = index
		end
	end
	if isOn ~= nil and isOn(CatRules.BALANCE_FLAG) and isOn(CatRules.LEGEND_LESS_FLAG) then
		-- (legendLess) the same step of LESS_TIERS; it needs payBalance and wins over it. (spaRarer) Or of the Spa
		-- Level's own table.
		tier += (2 + math.clamp(level or 1, 1, #CatRules.TABLES - 3)) * #CatRules.TIERS
	elseif isOn ~= nil and isOn(CatRules.BALANCE_FLAG) then
		tier += 2 * #CatRules.TIERS -- (payBalance) the same step of MIX_TIERS; it wins over rareMore
	elseif isOn ~= nil and isOn(CatRules.RARE_MORE_FLAG) then
		tier += #CatRules.TIERS -- (rareMore) the same step of MORE_TIERS
	end
	return tier
end

-- A tier number made safe: a whole number within TABLES, else tier 1. For a value read from an attribute.
function CatRules.cleanTier(raw: unknown): number
	if
		type(raw) ~= "number"
		or raw ~= raw
		or raw % 1 ~= 0
		or raw < 1
		or raw > #CatRules.TABLES * #CatRules.TIERS
	then
		return 1
	end
	return raw
end

-- Which step a tier number is (1 for a new spa up to #TIERS), whichever table it is from.
function CatRules.tierStep(tier: number?): number
	return (CatRules.cleanTier(tier) - 1) % #CatRules.TIERS + 1
end

-- The tier's own entry, from the table its number is in (TABLES).
function CatRules.tierEntry(tier: number?): Tier
	local clean = CatRules.cleanTier(tier)
	return CatRules.TABLES[(clean - 1) // #CatRules.TIERS + 1][CatRules.tierStep(clean)]
end

-- A live event's rare rush (EventRules, switch liveEvents, issue 1399) as rolls use it: 1 to 2, or 1 for anything
-- else (nil, a bad attribute).
function CatRules.cleanRush(times: unknown): number
	if type(times) ~= "number" or times ~= times or times <= 1 then
		return 1
	end
	return math.min(times, 2)
end

-- The ReplicatedStorage attribute EventService keeps with the running rush (EventRules.ATTRIBUTE_PREFIX .. "rareRush")
CatRules.RUSH_ATTRIBUTE = "Event_rareRush"
CatRules.RUSH_FROM = "Rare" -- a rare rush makes this rarity and every rarer one come more often
-- (dayEvents, tuning event.LuckyDay) the Rare and rarer share never passes this many percent with a rush: a rush
-- that would is made as small as it takes, and a share already there gets none
CatRules.RUSH_CAP = 60

-- `chances` with Rare and rarer `rush` times as likely (a live event's rareRush), the extra taken from Common, then
-- Uncommon; rounded to tenths of a percent with the total kept at 100. With no rush it is `chances` itself.
function CatRules.rushed(chances: { [string]: number }, rush: number?): { [string]: number }
	local times = CatRules.cleanRush(rush)
	if times == 1 then
		return chances
	end
	local from = table.find(CatRules.RARITIES, CatRules.RUSH_FROM) or #CatRules.RARITIES
	local share = 0
	for index = from, #CatRules.RARITIES do
		share += chances[CatRules.RARITIES[index]] or 0
	end
	if share <= 0 or share >= CatRules.RUSH_CAP then
		return chances
	end
	times = math.min(times, CatRules.RUSH_CAP / share)
	local out: { [string]: number } = {}
	local extra = 0
	for index, rarity in CatRules.RARITIES do
		local percent = chances[rarity] or 0
		if index >= from then
			local more = math.round(percent * times * 10) / 10
			extra += more - percent
			percent = more
		end
		out[rarity] = percent
	end
	for index = 1, from - 1 do
		local rarity = CatRules.RARITIES[index]
		local take = math.min(out[rarity], extra)
		out[rarity] = math.round((out[rarity] - take) * 10) / 10
		extra -= take
	end
	if extra > 0 then
		-- not enough below Rare to give (never at Design's caps): no rush rather than a total over 100
		return chances
	end
	return out
end

-- The chances at a tier (tier 1 when nil), with the Spa Sign's share `rarer` and a live event's rare rush `rush`.
function CatRules.chancesAt(tier: number?, rarer: number?, rush: number?): { [string]: number }
	return CatRules.rushed(CatRules.shifted(CatRules.tierEntry(tier).chances, rarer), rush)
end

-- A Spa Sign share as rolls use it: a number in (0, RARER_MOST], or 0 for anything else (nil, a bad attribute).
-- RARER_MOST is only the most an attribute is trusted for; the caps that decide a share are CatalogueRules' (the
-- Sign) and PerkRules' (pets and the Index). With the switch bigSteps those are 0.3 and 0.3, so this is their sum.
CatRules.RARER_MOST = 0.6
function CatRules.cleanRarer(share: unknown): number
	if type(share) ~= "number" or share ~= share or share <= 0 then
		return 0
	end
	return math.min(share, CatRules.RARER_MOST)
end

-- `chances` with `rarer` (the Spa Sign's share, 0.05 is 5%) of each rarity's chance moved one rarity up, rounded to
-- tenths of a percent so the board prints exactly what is rolled. The total stays 100 and no chance goes below 0;
-- Legendary keeps all of its own. With no share it is `chances` itself.
function CatRules.shifted(chances: { [string]: number }, rarer: number?): { [string]: number }
	local share = CatRules.cleanRarer(rarer)
	if share == 0 then
		return chances
	end
	local out: { [string]: number } = {}
	for _, rarity in CatRules.RARITIES do
		out[rarity] = chances[rarity] or 0
	end
	for index = 1, #CatRules.RARITIES - 1 do
		local from = CatRules.RARITIES[index]
		local into = CatRules.RARITIES[index + 1]
		local moved = math.round((chances[from] or 0) * share * 10) / 10
		out[from] -= moved
		out[into] += moved
	end
	for rarity, percent in out do
		out[rarity] = math.round(percent * 10) / 10
	end
	return out
end

-- The stars the next tier starts at (times starScale(isOn)), or nil at the top tier.
function CatRules.nextTierStars(tier: number?, isOn: ((flag: string) -> boolean)?): number?
	local following = CatRules.TIERS[CatRules.tierStep(tier) + 1] -- both tables start their steps at the same stars
	return if following then following.stars * CatRules.starScale(isOn) else nil
end

-- (switch catStash, issue 1329) set by the server's AssetStashService: told each rolled kind, so the cat's models are
-- back in ReplicatedStorage.Assets before the cat is used. None on clients and in the specs.
local usedHook: ((kind: string) -> ())? = nil
function CatRules.onRolled(hook: (kind: string) -> ())
	usedHook = hook
end
-- Tells it of a cat that comes without a roll (firstEpic's).
function CatRules.using(kind: string)
	local used = usedHook
	if used then
		used(kind)
	end
end

-- Whether a roll at these chances can bring a cat of rarity `atLeast` or rarer at all (a new spa's first tier may
-- not): the Catnip Bubble Bomb is only spent when it can.
function CatRules.rollsFrom(tier: number?, rarer: number?, rush: number?, atLeast: Rarity): boolean
	local from = table.find(CatRules.RARITIES, atLeast)
	if from == nil then
		return false
	end
	local chances = CatRules.chancesAt(tier, rarer, rush)
	for index = from, #CatRules.RARITIES do
		if (chances[CatRules.RARITIES[index]] or 0) > 0 then
			return true
		end
	end
	return false
end

-- One customer's cat. `random()` returns a number in [0, 1) (Random.new():NextNumber in the game). `tier` is the
-- spa's star tier (1 when nil) and `rarer` the Spa Sign's share (shifted; none when nil). The very first customer of
-- a save (`first`) always brings a common cat, so the board only lights up once its chances are true. (With the switch
-- firstEpic, issue 4732, SpaService sends FirstEpicRules' Epic cat in its place, with no roll.)
-- (switch spaSupplies) `atLeast` keeps the roll to that rarity and rarer ones, by the same chances among those (the
-- Catnip Bubble Bomb); with no chance of any of them (CatRules.rollsFrom) it is the normal roll.
function CatRules.roll(
	random: () -> number,
	first: boolean,
	tier: number?,
	rarer: number?,
	rush: number?,
	atLeast: Rarity?
): string
	local chances = CatRules.chancesAt(tier, rarer, rush)
	local rarity = "Common"
	if not first then
		local from = 1
		local whole = 100
		if atLeast ~= nil and CatRules.rollsFrom(tier, rarer, rush, atLeast) then
			from = table.find(CatRules.RARITIES, atLeast) or 1
			whole = 0
			for index = from, #CatRules.RARITIES do
				whole += chances[CatRules.RARITIES[index]]
			end
			rarity = CatRules.RARITIES[from]
		end
		local pick = random() * whole
		local total = 0
		for index = from, #CatRules.RARITIES do
			local candidate = CatRules.RARITIES[index]
			total += chances[candidate]
			if pick < total then
				rarity = candidate
				break
			end
		end
	end
	local cats = CatRules.roster()[rarity]
	local index = math.clamp(math.floor(random() * #cats) + 1, 1, #cats)
	local kind = cats[index]
	CatRules.using(kind)
	return kind
end

-- What a cat needs. Every cat needs the sponge and the brush; any cat rarer than common also has a wet coat
-- for the blow dryer, so rarer cats have more needs.
function CatRules.needs(name: string): { Need }
	local rarity = CatRules.rarityOf(name)
	if rarity == nil or rarity == "Common" then
		return { "mud", "tangles" }
	end
	return { "mud", "tangles", "wet" }
end

-- A customer's cat's needs: its rarity's (needs) plus each later need whose switch `isOn` and whose chance
-- (WashDraft.NEED_CHANCES) comes up. `random()` returns a number in [0, 1). With the switches off this is needs(name).
function CatRules.rollNeeds(
	name: string,
	random: () -> number,
	isOn: (flag: string) -> boolean
): { Need }
	local out = CatRules.needs(name)
	local rarity = CatRules.rarityOf(name) or "Common"
	for _, need in CatRules.LATER_NEEDS do
		local chance = WashDraft.NEED_CHANCES[need][rarity] or 0
		if isOn(WashDraft.NEED_FLAG[need]) and random() * 100 < chance then
			table.insert(out, need)
		end
	end
	return out
end

-- `needs` without the later needs that are off (needOn): a cat rolled with a smell keeps it only while bubbleBath
-- (or dirtLevels) is on, so switching a step off takes it out of the cats already waiting too.
function CatRules.liveNeeds(needs: { Need }, isOn: (flag: string) -> boolean): { Need }
	local out: { Need } = {}
	for _, need in needs do
		if CatRules.needOn(need, isOn) then
			table.insert(out, need)
		end
	end
	return out
end

-- The needs whose station is not in `stations` (built stations plus the starting ones). None while `isOn` says the
-- dirt levels are on, since then no step waits on a station.
function CatRules.lockedNeeds(
	needs: { Need },
	stations: { [string]: boolean },
	isOn: ((flag: string) -> boolean)?
): { Need }
	local locked: { Need } = {}
	if isOn and isOn(CatRules.DIRT_FLAG) then
		return locked
	end
	for _, need in needs do
		local station = CatRules.NEED_STATION[need]
		if not (CatRules.STARTING_STATIONS[station] or stations[station]) then
			table.insert(locked, need)
		end
	end
	return locked
end

export type BoardLine = { rarity: Rarity, percent: number, cats: { string } }

-- The chance board's lines at a star tier, read straight from TIERS and ROSTER (the tables roll uses), rarest
-- last. The board shows these and nothing else, so a shown chance is always the real one.
function CatRules.boardLines(tier: number?, rarer: number?, rush: number?): { BoardLine }
	local chances = CatRules.chancesAt(tier, rarer, rush)
	local lines: { BoardLine } = {}
	for _, rarity in CatRules.RARITIES do
		table.insert(lines, {
			rarity = rarity,
			percent = chances[rarity],
			cats = table.clone(CatRules.roster()[rarity]),
		})
	end
	return lines
end

-- A chance as the board prints it: "60%", "3.5%", "0.5%".
function CatRules.percentText(percent: number): string
	if percent == math.floor(percent) then
		return `{percent}%`
	end
	return `{string.format("%.1f", percent)}%`
end

-- What `name` pays. A cat not on the roster pays like a common one.
function CatRules.pay(name: string): Pay
	return CatRules.payFor(name, LiveFlags.isOn)
end

-- What `name` pays: BALANCED_PAY while payBalance is on (`isOn`), else PAY. Pure, for the specs.
function CatRules.payFor(name: string, isOn: (flag: string) -> boolean): Pay
	local rows = if isOn(CatRules.BALANCE_FLAG) then CatRules.BALANCED_PAY else CatRules.PAY
	return rows[CatRules.rarityOf(name) or "Common"]
end

return table.freeze(CatRules)
