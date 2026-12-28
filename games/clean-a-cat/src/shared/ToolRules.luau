--!strict
-- ToolRules: the tools on the Tools board, bought once with coins and kept forever (save.tools). Pure, so
-- tests/specs/ToolRules.spec.luau covers it; ToolService checks a purchase with it on the server and the scrub
-- reads the owned tools on the client. Prices are draft tuning from the first session plan.

local WashDraft = require(script.Parent:WaitForChild("WashDraft"))
local WashPace = require(script.Parent:WaitForChild("WashPace"))

local ToolRules = {}

export type Tool = {
	name: string, -- what the board and notices say
	price: number, -- coins
	spongeRadius: number?, -- studs; a wider scrub than ScrubRules.SPONGE_RADIUS
	brushStrokes: number?, -- strokes that brush the tangles out, fewer than SpaRules.BRUSH_STROKES
	flag: string?, -- a LiveFlags switch: while it is off the tool is not offered (offered)
	-- (switch toolLevels, issue 2915) the level line it is a step of: the hand tool's kind (KINDS), its level (2 or
	-- 3; level 1 is the tool every player starts with) and the id that must be owned first
	kind: string?,
	level: number?,
	needs: string?,
	-- the Icons name for the board and Build window (ShopTool<id> when nil); every level has its own since issue 2934
	icon: string?,
	rinseTimes: number?, -- how many times as quick the rinse soaks the foam (the Shower)
	clawTimes: number?, -- how many times as quick a held press clips a paw (the Nail Clipper)
	dryTimes: number?, -- how many times as quick a held press dries the cat (the Blow Dryer)
	-- (issue 2975, spec features/late-upgrade-pay.md call 5) a switch that must also be on for the tool to be sold;
	-- an owner keeps it and its level either way (the Super Brush needs washPace: without it its 1.7 strokes round
	-- to the Pro Brush's 2)
	saleFlag: string?,
}

-- (switch toolLevels, issue 2915; spec docs/design/clean-a-cat/features/reel-progression-check.md, tuning.md
-- section 6) Every hand tool gets a level 2 and a level 3, each about 15% quicker at its step (tool.levelSpeed):
-- a wider sponge, fewer brush strokes, a quicker rinse, a shorter hold on a paw. Bubble Soap and the Pro Brush are
-- the Sponge's and the Brush's level 2, so a save that owns them keeps them as level 2. Level 3 needs level 2.
-- With the switch off nothing changes: the level 3 tools, the Shower and the Nail Clipper are not offered and do not
-- count. The server sets the Player attribute ToolLevel_<kind> (1 to 3) for the tool model's look (issue 2916).
ToolRules.LEVELS_FLAG = "toolLevels"
ToolRules.LEVEL_SPEED = 0.15 -- step time taken off by each level
ToolRules.LEVEL_ATTRIBUTE_PREFIX = "ToolLevel_"
ToolRules.KINDS = table.freeze({ "Sponge", "Brush", "Shower", "Clipper", "Dryer" }) :: { string }
-- (issue 4729; Derek 2026-12-27: "add upgrades to make blow dryer faster") The Blow Dryer's levels need this switch on
-- top of toolLevels: with it off there is no Dryer row or shelf, nothing of it is sold and a level owned does not
-- count. Each level is a bigger step than the other tools' 15%, so it is felt: DryStepRules' 3.5 s hold takes 2.5 s at
-- level 2 and 1.6 s at level 3. Sold only while the dry is the player's own hold (saleFlag dryHold).
ToolRules.DRYER_FLAG = "dryerLevels"
ToolRules.KIND_FLAGS = table.freeze({ Dryer = ToolRules.DRYER_FLAG }) :: { [string]: string }
ToolRules.MAX_LEVEL = 3
-- (switch toolRows, issue 3362; Derek 2026-12-16: "make the tool upgrades more expensive and have them be like a set
-- tool that doesn't move") With it on, each hand tool is one fixed row that keeps its place, its picture and price
-- step to the next level, and the top level reads Maxed (BuildViewRules.upgrades); the levels cost more (ROW_PRICES,
-- one table for the server's check and every screen). Needs toolLevels. Level 2 of the Sponge stays 30: it is the
-- first buy of the first session. Each step is about 2 to 3 times the one before, so a tool is a goal for the hour,
-- not the minute.
ToolRules.ROWS_FLAG = "toolRows"
ToolRules.ROW_PRICES = table.freeze({
	BubbleSoap = 30,
	ProBrush = 300,
	SpongeL3 = 600,
	BrushL3 = 1500,
	ShowerL2 = 600,
	ShowerL3 = 3000,
	ClipperL2 = 900,
	ClipperL3 = 4000,
	DryerL2 = 900,
	DryerL3 = 4000,
}) :: { [string]: number }
-- (switch toolSteep, issue 4014; Derek 2026-12-22: "also make tools upgrades (later ones especially more expensive)")
-- On top of toolRows, the levels cost more again and level 3 the most: a level 3 is a goal for the evening, beside the
-- Grooming Room and Spa Tier 3, where all of them together were under two hours of washing (tuning.md section 6). The
-- Sponge's level 2 stays the first buy of the first session, and the Brush's the goal "Upgrade the Brush". The bows go
-- up with it (BowRules.STEEP_PRICES).
ToolRules.STEEP_FLAG = "toolSteep"
ToolRules.STEEP_PRICES = table.freeze({
	BubbleSoap = 30,
	ProBrush = 400,
	SpongeL3 = 2500,
	BrushL3 = 6000,
	ShowerL2 = 1200,
	ShowerL3 = 12000,
	ClipperL2 = 2000,
	ClipperL3 = 20000,
	DryerL2 = 2000,
	DryerL3 = 20000,
}) :: { [string]: number }
-- (switch toolsMaxed, issue 4013) a tool or bow with nothing left to buy keeps its row, reading Maxed
-- (BuildViewRules.upgrades)
ToolRules.MAXED_FLAG = "toolsMaxed"
-- one level's speed: the step takes (1 - LEVEL_SPEED) of the time, so it goes this many times as quick
local LEVEL_TIMES = 1 / (1 - ToolRules.LEVEL_SPEED)

ToolRules.TOOLS = table.freeze({
	BubbleSoap = table.freeze({
		name = "Bubble Soap",
		price = 30,
		spongeRadius = 1.4,
		kind = "Sponge",
		level = 2,
	}) :: Tool,
	ProBrush = table.freeze({ -- WashDraft (#267)
		name = WashDraft.PRO_BRUSH.name,
		price = WashDraft.PRO_BRUSH.price,
		brushStrokes = WashDraft.PRO_BRUSH.brushStrokes,
		flag = WashDraft.PRO_BRUSH.flag,
		kind = "Brush",
		level = 2,
	}) :: Tool,
	-- (toolLevels) a radius about 8% wider scrubs about 15% more fur a stroke
	SpongeL3 = table.freeze({
		name = "Super Sponge",
		price = 250,
		spongeRadius = 1.52,
		flag = ToolRules.LEVELS_FLAG,
		kind = "Sponge",
		level = 3,
		needs = "BubbleSoap",
	}) :: Tool,
	-- (toolLevels) strokes are of the old hand brush's 3, as the Pro Brush's 2 (WashPace.toolStrokes)
	BrushL3 = table.freeze({
		name = "Super Brush",
		price = 600,
		brushStrokes = 1.7,
		flag = ToolRules.LEVELS_FLAG,
		kind = "Brush",
		level = 3,
		needs = "ProBrush",
		saleFlag = "washPace", -- WashPace.FLAG
	}) :: Tool,
	ShowerL2 = table.freeze({
		name = "Pro Shower",
		price = 250,
		rinseTimes = LEVEL_TIMES,
		flag = ToolRules.LEVELS_FLAG,
		kind = "Shower",
		level = 2,
	}) :: Tool,
	ShowerL3 = table.freeze({
		name = "Super Shower",
		price = 1200,
		rinseTimes = LEVEL_TIMES * LEVEL_TIMES,
		flag = ToolRules.LEVELS_FLAG,
		kind = "Shower",
		level = 3,
		needs = "ShowerL2",
	}) :: Tool,
	ClipperL2 = table.freeze({
		name = "Pro Clipper",
		price = 400,
		clawTimes = LEVEL_TIMES,
		flag = ToolRules.LEVELS_FLAG,
		kind = "Clipper",
		level = 2,
	}) :: Tool,
	ClipperL3 = table.freeze({
		name = "Super Clipper",
		price = 1500,
		clawTimes = LEVEL_TIMES * LEVEL_TIMES,
		flag = ToolRules.LEVELS_FLAG,
		kind = "Clipper",
		level = 3,
		needs = "ClipperL2",
	}) :: Tool,
	-- (dryerLevels, issue 4729)
	DryerL2 = table.freeze({
		name = "Pro Dryer",
		price = 600,
		dryTimes = 3.5 / 2.5,
		flag = ToolRules.LEVELS_FLAG,
		kind = "Dryer",
		level = 2,
		saleFlag = "dryHold", -- DryStepRules.HOLD_FLAG
	}) :: Tool,
	DryerL3 = table.freeze({
		name = "Super Dryer",
		price = 2000,
		dryTimes = 3.5 / 1.6,
		flag = ToolRules.LEVELS_FLAG,
		kind = "Dryer",
		level = 3,
		needs = "DryerL2",
		saleFlag = "dryHold",
	}) :: Tool,
}) :: { [string]: Tool }

-- board order; every id is a key of TOOLS. The first two keep their shelves on the Tools board model.
ToolRules.IDS = table.freeze({
	"BubbleSoap",
	"ProBrush",
	"SpongeL3",
	"BrushL3",
	"ShowerL2",
	"ShowerL3",
	"ClipperL2",
	"ClipperL3",
	"DryerL2",
	"DryerL3",
})
ToolRules.ATTRIBUTE_PREFIX = "Tool_" -- the server sets Player attribute Tool_<id> = true for each owned tool
ToolRules.PROMPT_REACH = 10 -- studs; the board's prompt shows within this distance
-- A buy on the board is a short hold, never a tap (issue 908: in the big spa one E press at the counter took the cat
-- and bought Bubble Soap off the board 9.6 studs away). A quick E for another prompt starts and ends the hold before it
-- buys anything; a pill tap holds the full time (PromptController), so phones still buy with one tap.
ToolRules.BUY_HOLD = 0.4
ToolRules.SERVER_REACH = 16 -- studs; the server's distance check, with room for lag

export type Wallet = {
	coins: number,
	tools: { [string]: boolean },
}

-- The coins tool `id` costs under the switches `isOn` (nil: the base price): ROW_PRICES with toolRows and toolLevels
-- on, STEEP_PRICES with toolSteep on as well.
function ToolRules.priceOf(id: string, isOn: ((flag: string) -> boolean)?): number
	local tool = ToolRules.TOOLS[id]
	if tool == nil then
		return 0
	end
	if isOn and isOn(ToolRules.ROWS_FLAG) and isOn(ToolRules.LEVELS_FLAG) then
		local prices = if isOn(ToolRules.STEEP_FLAG)
			then ToolRules.STEEP_PRICES
			else ToolRules.ROW_PRICES
		local raised: number? = prices[id]
		if raised then
			return raised
		end
	end
	return tool.price
end

-- Can `wallet` buy tool `id`? Returns false plus a short reason the player can read. `isOn` picks the price.
function ToolRules.canBuy(
	wallet: Wallet,
	id: string,
	isOn: ((flag: string) -> boolean)?
): (boolean, string?)
	local tool = ToolRules.TOOLS[id]
	if tool == nil then
		return false, "Unknown tool"
	end
	if wallet.tools[id] then
		return false, "Already yours"
	end
	local needs = tool.needs
	if needs ~= nil and not wallet.tools[needs] then
		return false, `Needs {ToolRules.TOOLS[needs].name} first` -- (toolLevels) level 3 after level 2
	end
	local price = ToolRules.priceOf(id, isOn)
	if not (wallet.coins >= price) then
		return false, `Needs {price} coins`
	end
	return true, nil
end

-- Takes the price and adds the tool when canBuy allows it. Returns the coins spent (0 when refused).
function ToolRules.buy(wallet: Wallet, id: string, isOn: ((flag: string) -> boolean)?): number
	if not ToolRules.canBuy(wallet, id, isOn) then
		return 0
	end
	local price = ToolRules.priceOf(id, isOn)
	wallet.coins -= price
	wallet.tools[id] = true
	return price
end

-- Whether the level line `kind` is in the game: always, or with its own switch on as well (KIND_FLAGS).
function ToolRules.kindOn(kind: string, isOn: (flag: string) -> boolean): boolean
	local own: string? = ToolRules.KIND_FLAGS[kind]
	return own == nil or (isOn(own) and isOn(ToolRules.LEVELS_FLAG))
end

-- Whether tool `id` is in the game under the switches `isOn`: its own switch is on (or it has none), or it is a step
-- of a level line and toolLevels is on (so the Pro Brush, held on dev, is the Brush's level 2 with the levels).
function ToolRules.live(id: string, isOn: (flag: string) -> boolean): boolean
	local tool = ToolRules.TOOLS[id]
	if tool == nil then
		return false
	end
	local kind = tool.kind
	if kind ~= nil then
		if not ToolRules.kindOn(kind, isOn) then
			return false
		end
		if isOn(ToolRules.LEVELS_FLAG) then
			return true
		end
	end
	local flag = tool.flag
	return flag == nil or isOn(flag)
end

-- Whether tool `id` may be bought under `isOn`: in the game (live) and its saleFlag, if any, on.
function ToolRules.forSale(id: string, isOn: (flag: string) -> boolean): boolean
	if not ToolRules.live(id, isOn) then
		return false
	end
	local sale = ToolRules.TOOLS[id].saleFlag
	return sale == nil or isOn(sale)
end

-- The ids the board shows and the server takes: IDS less those whose switch `isOn` says is off (forSale).
function ToolRules.offered(isOn: (flag: string) -> boolean): { string }
	local out: { string } = {}
	for _, id in ToolRules.IDS do
		if ToolRules.forSale(id, isOn) then
			table.insert(out, id)
		end
	end
	return out
end

-- (toolLevels) The level of the player's `kind` tool: 1, or the highest level of an owned tool of that kind that is
-- in the game.
function ToolRules.level(
	kind: string,
	owns: (id: string) -> boolean,
	isOn: (flag: string) -> boolean
): number
	local best = 1
	for id, tool in ToolRules.TOOLS do
		local level = tool.level
		if
			tool.kind == kind
			and level
			and level > best
			and owns(id)
			and ToolRules.live(id, isOn)
		then
			best = level
		end
	end
	return best
end

-- (toolLevels) The id of the `kind` tool at `level`, or nil.
function ToolRules.idAt(kind: string, level: number): string?
	for _, id in ToolRules.IDS do
		local tool = ToolRules.TOOLS[id]
		if tool.kind == kind and tool.level == level then
			return id
		end
	end
	return nil
end

-- The Tools board's shelves. With toolLevels off, the tools that are not only level steps (Bubble Soap and the Pro
-- Brush, the shelves the board model has), as before; with it on, one shelf a kind (KINDS) in the game.
function ToolRules.shelves(isOn: (flag: string) -> boolean): { string }
	if isOn(ToolRules.LEVELS_FLAG) then
		local kinds: { string } = {}
		for _, kind in ToolRules.KINDS do
			if ToolRules.kindOn(kind, isOn) then
				table.insert(kinds, kind)
			end
		end
		return kinds
	end
	local out: { string } = {}
	for _, id in ToolRules.IDS do
		if ToolRules.TOOLS[id].flag ~= ToolRules.LEVELS_FLAG then
			table.insert(out, id)
		end
	end
	return out
end

-- The tool a shelf (from shelves) shows: with toolLevels off the shelf's own tool while it is in the game; with it
-- on, the next level of the shelf's kind, or the top level once that is owned. Nil: nothing on that shelf.
function ToolRules.onShelf(
	shelf: string,
	isOn: (flag: string) -> boolean,
	owns: (id: string) -> boolean
): string?
	if not isOn(ToolRules.LEVELS_FLAG) then
		return if ToolRules.live(shelf, isOn) then shelf else nil
	end
	local level = ToolRules.level(shelf, owns, isOn)
	local id = ToolRules.idAt(shelf, math.min(level + 1, ToolRules.MAX_LEVEL))
	if id == nil or not ToolRules.live(id, isOn) then
		return nil
	end
	-- a tool not for sale shows only once owned (the top level kept)
	if owns(id) or ToolRules.forSale(id, isOn) then
		return id
	end
	-- (toolsMaxed, issue 4013) the next level is not for sale (the Super Brush without washPace): the level owned stays
	return if level > 1 and isOn(ToolRules.MAXED_FLAG) then ToolRules.idAt(shelf, level) else nil
end

-- The rows the Build window shows, one id each. With toolLevels off, every offered tool (as before). With it on,
-- one row a kind: the next level to buy, or the top level once it is owned.
function ToolRules.rows(isOn: (flag: string) -> boolean, owns: (id: string) -> boolean): { string }
	if not isOn(ToolRules.LEVELS_FLAG) then
		return ToolRules.offered(isOn)
	end
	local out: { string } = {}
	for _, kind in ToolRules.KINDS do
		local id = ToolRules.onShelf(kind, isOn, owns)
		if id ~= nil then
			table.insert(out, id)
		end
	end
	return out
end

-- (toolLevels) How many times as quick the rinse (`field` "rinseTimes"), the claw clip ("clawTimes") or the blow dry
-- ("dryTimes") goes with the owned tools: the best owned tool in the game, 1 without one.
function ToolRules.times(
	field: "rinseTimes" | "clawTimes" | "dryTimes",
	owns: (id: string) -> boolean,
	isOn: (flag: string) -> boolean
): number
	local best = 1
	for id, tool in ToolRules.TOOLS do
		local times: number? = if field == "rinseTimes"
			then tool.rinseTimes
			elseif field == "clawTimes" then tool.clawTimes
			else tool.dryTimes
		if times and times > best and owns(id) and ToolRules.live(id, isOn) then
			best = times
		end
	end
	return best
end

-- The brush strokes for a player who owns the tools for which `owns(id)` is true: the fewest, `base` without one.
-- A tool whose switch is off (`isOn`) does not count, so turning it off puts the hand brush back. A tool's strokes
-- are of the old hand brush's 3; with a longer brushing (`base` more, switch washPace) they keep the same share.

function ToolRules.brushStrokes(
	base: number,
	owns: (id: string) -> boolean,
	isOn: (flag: string) -> boolean
): number
	local strokes = base
	for id, tool in ToolRules.TOOLS do
		local fewer = if tool.brushStrokes
			then WashPace.toolStrokes(tool.brushStrokes, base)
			else nil
		if fewer and fewer < strokes and owns(id) and ToolRules.live(id, isOn) then
			strokes = fewer
		end
	end
	return strokes
end

-- The sponge radius for a player who owns the tools for which `owns(id)` is true: the widest one. A tool whose
-- switch `isOn` says is off does not count (the Super Sponge without toolLevels); without `isOn` every tool counts.
function ToolRules.spongeRadius(
	base: number,
	owns: (id: string) -> boolean,
	isOn: ((flag: string) -> boolean)?
): number
	local radius = base
	for id, tool in ToolRules.TOOLS do
		local wider = tool.spongeRadius
		if wider and wider > radius and owns(id) and (isOn == nil or ToolRules.live(id, isOn)) then
			radius = wider
		end
	end
	return radius
end

return table.freeze(ToolRules)
