--!strict
-- BuildViewRules: what the Build window (UI/BuildWindow, issue 751, Derek 2026-11-26: the tidy HUD "looks like its
-- missing build/upgrades") shows, from BuildRules, ToolRules and BowRules. Two lists: the builds the Builds board
-- offers, in its order, and the upgrades the Tools board sells (each tool, then the next bow). Each row says what it
-- is, what it costs or how long is left, and whether it can be started now as far as the client knows (the server
-- checks again). Nothing here sells Robux: Finish now stays on the board. Pure, so
-- tests/specs/BuildViewRules.spec.luau covers it.
local BowRules = require(script.Parent:WaitForChild("BowRules"))
local BuildLineRules = require(script.Parent:WaitForChild("BuildLineRules"))
local BuildRules = require(script.Parent:WaitForChild("BuildRules"))
local CatalogueRules = require(script.Parent:WaitForChild("CatalogueRules"))
local LockWordsRules = require(script.Parent:WaitForChild("LockWordsRules"))
local PawLess = require(script.Parent:WaitForChild("PawLess"))
local SpaTierRules = require(script.Parent:WaitForChild("SpaTierRules"))
local ToolRules = require(script.Parent:WaitForChild("ToolRules"))
local WaitWindowRules = require(script.Parent:WaitForChild("WaitWindowRules"))

local BuildViewRules = {}

BuildViewRules.WINDOW = "Build"
BuildViewRules.FLAG = "buildWindow"
BuildViewRules.TITLE = "Build and upgrades"
BuildViewRules.BUILDS_FLAG = "builds" -- the Builds board's switch: no builds without it
BuildViewRules.TOOLS_FLAG = "toolsBoard" -- the Tools board's: no tools or bows without it

-- Tier slots (switch tierSlots, issue 1223; Derek 2026-11-29: an upgrade "stay[s] in the same slot" and after a buy
-- shows "tier 1 -> tier 2 (+10$)", then "tier 2 -> tier 3"). With it on, a line of builds that each need the one before
-- (the tubs, the hotel's rooms) is ONE row that steps to the next tier after each build, and the bow row is a "Bow
-- upgrade" that says the tier it goes from and to and what it adds a cat. The picture is the next tier's.
BuildViewRules.TIER_FLAG = "tierSlots"
export type Chain = {
	name: string, -- the slot's name
	ids: { string }, -- BuildRules ids, each needing the one before
	unit: string, -- what the tiers count: "tubs", "rooms"
	base: number, -- how many there are before the first id is built
	tiers: boolean?, -- say "Tier 1 to 2" (the Counter) instead of counting units
	own: boolean?, -- (buildLines) each step keeps its own name and words (the decor)
}
BuildViewRules.CHAINS = table.freeze({
	table.freeze({
		name = "Tub upgrade",
		ids = table.freeze({ "SecondTub", "ThirdTub", "FourthTub" }),
		unit = "tubs",
		base = 1,
	}),
	table.freeze({
		name = "Hotel rooms",
		ids = table.freeze({ "HotelRoom3", "HotelRoom4" }),
		unit = "rooms",
		base = 2,
	}),
	-- the Build catalogue's Counter (switch buildCatalogue, issue 1374): wood, painted, marble, gold marble
	table.freeze({
		name = "Counter upgrade",
		ids = table.freeze({ "Counter1", "Counter2", "Counter3", "Counter4" }),
		unit = "tiers",
		base = 0,
		tiers = true,
	}),
	-- the seats outside (switch waitSeats): chairs, a bench, a covered bench
	table.freeze({
		name = "Waiting seats upgrade",
		ids = table.freeze({ "WaitSeats1", "WaitSeats2", "WaitSeats3" }),
		unit = "tiers",
		base = 0,
		tiers = true,
	}),
	-- the Spa Sign (switch doorSign): wood, neon, gold
	table.freeze({
		name = "Spa Sign upgrade",
		ids = table.freeze({ "SpaSign1", "SpaSign2", "SpaSign3" }),
		unit = "tiers",
		base = 0,
		tiers = true,
	}),
	-- the Rinser (switch rinser): hand jug, hose, rain shower, spa jets
	table.freeze({
		name = "Rinser upgrade",
		ids = table.freeze({ "Rinser1", "Rinser2", "Rinser3", "Rinser4" }),
		unit = "tiers",
		base = 0,
		tiers = true,
	}),
}) :: { Chain }

local chainOf: { [string]: Chain } = {}
for _, chain in BuildViewRules.CHAINS do
	for _, id in chain.ids do
		chainOf[id] = chain
	end
end

-- (switch buildLines, issue 1864) every line of BuildLineRules is one row at its next step: the chain above with
-- the same first build where there is one (the tubs keep counting tubs), else one made from the line.
local lineChainOf: { [string]: Chain } = {}
for _, line in BuildLineRules.LINES do
	local known: Chain? = chainOf[line.ids[1]]
	local made: Chain = {
		name = line.name,
		ids = line.ids,
		unit = "tiers",
		base = 0,
		tiers = not line.own,
		own = line.own,
	}
	local chain: Chain = if known and #known.ids == #line.ids then known else made
	for _, id in line.ids do
		lineChainOf[id] = chain
	end
end

-- The one id a chain's slot shows: the first not built yet, or the last when every one is built. `offered` is the
-- ids the board offers now (a chain shows only those).
function BuildViewRules.chainStep(
	chain: Chain,
	built: { [string]: boolean },
	offered: { [string]: boolean }
): string?
	local last: string? = nil
	for _, id in chain.ids do
		if offered[id] then
			last = id
			if not built[id] then
				return id
			end
		end
	end
	return last
end

-- How many of a chain's tiers are built, counting its base: 1 tub before the Second Tub.
function BuildViewRules.chainHave(chain: Chain, built: { [string]: boolean }): number
	local have = chain.base
	for _, id in chain.ids do
		if built[id] then
			have += 1
		end
	end
	return have
end

-- Each build, tool and bow tier its own picture (issue 1122, Derek 2026-11-27: buyable items sharing one icon;
-- Model-Agent's group uploads): the Icons names ShopBuild<id>, ShopTool<id> and ShopBow<tier>. The Ribbon bow, which
-- is free, keeps the plain bow, and the VIP Room, gone from the game (noVipRoom), the plain build picture.
-- (spaTiers) the tier ups have their own pictures, the spa front at that tier (ShopBuildSpaTier2 and 3); the Build
-- window puts the tier's number on a badge over them
local PLAIN: { [string]: string } = { VipRoom = "Build", Ribbon = "Bow" }

-- (buildRead, issue 1508; Derek 2026-12-02: "its also hard to tell what they give as bonuses / do so make that a text
-- section") What a row's build, tool or bow does, in plain words, for its own line. Client only; off by default.
BuildViewRules.READ_FLAG = "buildRead"
local TUB_DOES = "One more cat waits, +2 coins a cat"
-- (counterSteps) the tub's line once the counter's places come from the Counter steps
BuildViewRules.TUB_STEPS_DOES = "One more tub, +2 coins a cat"
-- (roomsGone, issue 4441) the Cat Hotel's line once expeditions took the place of stays that paid
BuildViewRules.HOTEL_TRIPS_DOES = "Opens expeditions"
local DOES: { [string]: string } = {
	SecondTub = TUB_DOES,
	ThirdTub = TUB_DOES,
	FourthTub = TUB_DOES,
	VipRoom = "Special visitors come more often",
	Garden = "Looks nice", -- decor since the tip jar went (issue 2311)
	CatHotel = "Cats stay and pay while you are away",
	HotelRoom3 = "One more hotel room",
	HotelRoom4 = "One more hotel room",
	BubbleSoap = "A bigger sponge: scrub faster",
	ProBrush = "Brush tangles out faster",
	SpongeL3 = "Biggest sponge: fastest scrub",
	BrushL3 = "Brush tangles out fastest",
	ShowerL2 = "Rinse foam off faster",
	ShowerL3 = "Rinse foam off fastest",
	ClipperL2 = "Clip claws faster",
	ClipperL3 = "Clip claws fastest",
	DryerL2 = "Dry cats faster",
	DryerL3 = "Dry cats fastest",
}

-- (counterSteps) What a Counter step's places read as on its row.
function BuildViewRules.placesSay(places: number): string
	return `{places} cats can wait`
end

-- (switch buildBits, issue 1864; Design's spa-lines.md, "The menu row": "The number change in pictures and digits,
-- not words: a seat picture with "2 → 3", a coin with "+5%""; Derek, 2026-12-06: "less text more symbols/icons and
-- numbers/percents") With the switch on a row's "what it does" line is small pictures with digits: the step's own
-- picture with its count before and after, then one picture a bonus. A build with no number to show keeps its
-- words. Client only; needs buildRead (the line it replaces); off by default.
BuildViewRules.BITS_FLAG = "buildBits"
BuildViewRules.ARROW = "→"

export type Bit = { icon: string, text: string }

-- What a step counts, with the count before and after it: tubs, seats for waiting owners, hotel rooms.
local STEP_BITS: { [string]: { icon: string, from: number, to: number } } = {
	SecondTub = { icon = "ShopBuildSecondTub", from = 1, to = 2 },
	ThirdTub = { icon = "ShopBuildSecondTub", from = 2, to = 3 },
	FourthTub = { icon = "ShopBuildSecondTub", from = 3, to = 4 },
	WaitSeats1 = { icon = "ShopBuildWaitSeats1", from = 0, to = 2 },
	WaitSeats2 = { icon = "ShopBuildWaitSeats1", from = 2, to = 3 },
	WaitSeats3 = { icon = "ShopBuildWaitSeats1", from = 3, to = 4 },
	HotelRoom3 = { icon = "Hotel", from = 2, to = 3 },
	HotelRoom4 = { icon = "Hotel", from = 3, to = 4 },
}
local TUB_COINS = 2 -- coins a cat each tub adds (the tub rows' own words)
-- A perk's picture, in the order the bits show. Each is a share shown as a percent.
local PERK_BITS: { { key: string, icon: string } } = {
	{ key = "tips", icon = "Coins" },
	{ key = "wetTips", icon = "Coins" },
	{ key = "rarePay", icon = "Coins" },
	{ key = "pay", icon = "Coins" }, -- (tubLook) every cat's coins
	{ key = "patience", icon = "Heart" },
	{ key = "rarer", icon = "Sparkle" },
	{ key = "speed", icon = "Wet" },
}

local function percentOf(share: number): string
	local tenths = math.floor(share * 1000 + 0.5)
	return if tenths % 10 == 0 then `+{tenths // 10}%` else `+{tenths / 10}%`
end

-- The pictures and digits for build `id`: `perk` is its catalogue perk as the switches make it, `places` the cats
-- its Counter step lets wait (counterSteps), or nil. Empty when the build has no number to show.
function BuildViewRules.bitsOf(id: string, perk: CatalogueRules.Perk?, places: number?): { Bit }
	local out: { Bit } = {}
	local step = STEP_BITS[id]
	if step then
		table.insert(
			out,
			{ icon = step.icon, text = `{step.from} {BuildViewRules.ARROW} {step.to}` }
		)
	end
	if places then
		table.insert(
			out,
			{ icon = PawLess.icon("places"), text = `{places - 1} {BuildViewRules.ARROW} {places}` }
		)
	end
	if DOES[id] == TUB_DOES then
		table.insert(out, { icon = "Coins", text = `+{TUB_COINS}` })
	end
	if perk then
		local read = perk :: any
		for _, entry in PERK_BITS do
			local share = read[entry.key]
			if type(share) == "number" and share > 0 then
				table.insert(out, { icon = entry.icon, text = percentOf(share) })
			end
		end
		local refill = perk.refill
		if refill and refill > 0 then
			table.insert(out, { icon = "Clock", text = `-{refill}s` })
		end
	end
	return out
end

-- A bow step's coins a cat as a bit: "+2 → +4", or the best bow's "+6".
function BuildViewRules.bowBits(now: number, after: number?): { Bit }
	return {
		{
			icon = "Coins",
			text = if after then `+{now} {BuildViewRules.ARROW} +{after}` else `+{now}`,
		},
	}
end

-- The "what it does" line for `row`, or nil when there is nothing to say: a catalogue build's perk ("+2% tips"), a
-- build's or tool's own line, or a bow's coins ("+3 coins on every cat you wash").
function BuildViewRules.doesOf(row: Row): string?
	if row.kind == "bow" then
		local bonus: string? = nil
		for found in string.gmatch(row.say, "%+(%d+) a cat") do
			bonus = found
		end
		return if bonus then `+{bonus} coins on every cat you wash` else nil
	end
	if row.kind == "build" and row.does ~= nil then
		return row.does -- the words `builds` wrote into the row's say, so restOf takes exactly them out
	end
	local perk = if row.kind == "build" then CatalogueRules.PERKS[row.id] else nil
	if perk then
		return perk.say
	end
	return DOES[row.id]
end

-- The row's other words with the "what it does" part taken out, so it is not said twice: "300 coins · 2m".
function BuildViewRules.restOf(row: Row, does: string?): string
	local say = row.say
	if does == nil then
		return say
	end
	local from, to = string.find(say, ` · {does}`, 1, true)
	if from and to then
		return string.sub(say, 1, from - 1) .. string.sub(say, to + 1)
	end
	from, to = string.find(say, `: {does}`, 1, true)
	if from and to then
		return string.sub(say, 1, from - 1) .. string.sub(say, to + 1)
	end
	return say
end

function BuildViewRules.buildIcon(id: string): string
	return PLAIN[id] or `ShopBuild{id}`
end

function BuildViewRules.toolIcon(id: string): string
	local tool = ToolRules.TOOLS[id]
	return (if tool then tool.icon else nil) or `ShopTool{id}` -- (toolLevels) a level's own picture
end

-- (buildTrack, issue 1957) What a row whose build is ready but not tapped yet says. The same words as the pill, so
-- the row and the pill agree; the pill is the only thing that finishes it, because nothing finishes by itself.
BuildViewRules.READY_SAY = "Tap to finish"

-- (switch rowFinish, issue 3355) the words on a ready row's own green button, which finishes it as the pill does
BuildViewRules.FINISH_FLAG = "rowFinish"
BuildViewRules.FINISH_WORD = "Finish"

-- (switch bigBuild, issue 3355; Derek 2026-12-16: "make the build buttons bigger not just small in the right side of
-- box (make sure its fine across all devices still)") A row's Build, Buy or Finish button sized from its row, in
-- design px: about three quarters of the row tall (never under `minTall`, the 44 real px tap floor, and 10 px inside
-- the row), words BIG_TEXT times larger, and at least BIG_WIDE times as wide as tall. It never takes more than
-- BIG_SHARE of the room beside the picture, so the name keeps the rest, unless its words need more.
-- `wordWide(size)` measures the button's words at a text size.
BuildViewRules.BIG_FLAG = "bigBuild"
BuildViewRules.BIG_TALL = 0.74
BuildViewRules.BIG_TEXT = 1.3
BuildViewRules.BIG_WIDE = 1.9
BuildViewRules.BIG_SHARE = 0.42
BuildViewRules.BIG_PAD = 40

export type BigButton = { width: number, height: number, text: number }

function BuildViewRules.bigButton(
	rowTall: number,
	minTall: number,
	text: number,
	wordWide: (size: number) -> number,
	room: number
): BigButton
	local height = math.max(
		minTall,
		math.min(math.floor(rowTall * BuildViewRules.BIG_TALL + 0.5), rowTall - 10)
	)
	local size = math.floor(text * BuildViewRules.BIG_TEXT + 0.5)
	local need = math.ceil(wordWide(size)) + 24
	local width =
		math.max(need + BuildViewRules.BIG_PAD - 24, math.ceil(height * BuildViewRules.BIG_WIDE))
	width = math.min(width, math.max(need, math.floor(room * BuildViewRules.BIG_SHARE)))
	return { width = width, height = height, text = size }
end

function BuildViewRules.bowIcon(tier: string): string
	return PLAIN[tier] or `ShopBow{tier}`
end

-- (spaTiers) the most pictures a waiting tier up shows beside its lock, so the row's name keeps its room on a phone
BuildViewRules.LOCK_ICONS = 3

-- "buy": the button shows; "running": counting down; "ready": its time is up and it waits for the player's tap on
-- its green pill (buildTrack); "locked": waits for something else; "done": built or owned
export type Row = {
	kind: string, -- "build", "tool" or "bow"
	id: string, -- a BuildRules id, a ToolRules id or a BowRules tier
	name: string,
	say: string,
	state: string,
	action: string?, -- the button's words while state is "buy"
	icon: string, -- an Icons name
	price: number?, -- the coin price while state is "buy"
	short: boolean?, -- true while the player has fewer coins than the price: the button shows grey (markShort, #825)
	group: string?, -- "decor": the Build window's Decor tab shows the row (BuildTabRules, issue 1392)
	does: string?, -- a catalogue build's "what it does" words as the switches make them (bigSteps), for doesOf
	pips: number?, -- (buildLines) how many of the row's line are built, and of how many: the row's dots
	pipsOf: number?,
	lockIcon: string?, -- (buildLines) the picture of the build that opens this locked row: a lock, no sentence
	lockIcons: { string }?, -- (spaTiers) a tier up that waits: the pictures of the builds it still needs, LOCK_ICONS at most
	lockTier: number?, -- (spaTiers) the spa tier that opens this locked row: a lock and a badge with the number
	tier: number?, -- (spaTiers) a tier up's row: the tier it gives, drawn as a badge on its picture
	bits: { Bit }?, -- (buildBits) the "what it does" line as pictures with digits; nil or empty keeps the words
	busy: boolean?, -- (busyRows) true while the row could be built but the one builder is busy: a tap offers the pass
	piece: number?, -- (buildPieces) this build's number among the pieces of the next spa tier, drawn on its picture
	maxed: boolean?, -- (toolRows, toolsMaxed) a hand tool or the bow at its top level: the row stays, its button reads Maxed and cannot be tapped
	pieces: { Piece }?, -- (buildPieces) a waiting tier up: every piece it needs, numbered, each with its picture
	needs: { string }?, -- (spaTiers) a tier up: every build it asks for, built or not, as the switches make its list
	brings: { { rarity: string, cat: string, percent: string } }?, -- (spaRarer) a tier up: the rarer cats and their chances then
}

-- (switch buildPieces, issue 2213; Derek's barber references, b04: "add the numbered row and one picture per
-- piece") With spaTiers on, the next tier up's needs are its numbered pieces: each one's row wears its number on its
-- picture, and the tier up's row, while it waits, shows every piece as a number and a picture, ticked once built. No
-- Robux skip on the level (their "Buy level" button is pressure to pay). Client only; off by default.
BuildViewRules.PIECES_FLAG = "buildPieces"

export type Piece = { number: number, icon: string, done: boolean, name: string? }

-- (switch toolLocks, issue 2212; barber references b02 and b07: the next tool tiers shown locked and what opens them)
-- The Upgrades tab lists every bow tier after the next one too: dark, a lock and the picture of the bow bought before
-- it, with its tier's number and what it pays. No button: tiers are still bought in order. Client only; off by default.
BuildViewRules.LOCKS_FLAG = "toolLocks"

type IsOn = (flag: string) -> boolean

-- (switch busyOffer, issue 1741, Derek 2026-12-04: "possibly prompt players to buy the 2nd builder pass ... when they go
-- to do that") The Build window's calm line while the one builder is busy: "Your builder is busy" with a See button
-- that opens the Shop at the Second Builder pass. True while the switch is on, the player has one builder and a build
-- row waits on another build. It is a line in the window the player opened: no pop-up, no timer, no price here.
BuildViewRules.BUSY_FLAG = "busyOffer"
BuildViewRules.BUSY_PASS = "SecondBuilder"
BuildViewRules.BUSY_BUY_FLAG = "busyBuy" -- (with busyOffer, issue 1863) a tap on the offer asks for the purchase prompt at once
BuildViewRules.BUSY_NAME = "Your builder is busy"
BuildViewRules.BUSY_SAY = "A second builder builds 2 at once"
BuildViewRules.BUSY_ACTION = "See"
BuildViewRules.BUSY_SHORT = "2 builders" -- the small pill at the tabs' end (buildTabs on)
BuildViewRules.BUSY_TINY = "x2" -- the same pill where the tabs leave no room for the words
local BUSY_WAIT = "Wait for the "
-- (switch busyRows, issue 1934, Derek 2026-12-06: "no need to put the wait for wood spa sign to finish on each one just
-- have it bring them to the second builder store page if they try to start something while there worker is already
-- working (and they don't already have the 2nd worker)") With one builder, a row that only waits on the busy
-- builder keeps its usual look, price and Build button, and is marked `busy`: the Build window's controller answers
-- its tap with the Second Builder offer and asks the server for no build. A player with two builders, both busy,
-- still reads the wait line.
BuildViewRules.BUSY_ROWS_FLAG = "busyRows"

function BuildViewRules.busyOffer(rows: { Row }, builders: number, isOn: IsOn): boolean
	if not isOn(BuildViewRules.BUSY_FLAG) or builders >= 2 or BuildRules.allNow(isOn) then
		return false -- (buildInstant, issue 4734) builds take no time, so no builder is ever busy
	end
	for _, row in rows do
		if
			row.kind == "build"
			and (
				row.busy == true
				or (row.state == "locked" and string.sub(row.say, 1, #BUSY_WAIT) == BUSY_WAIT)
			)
		then
			return true
		end
	end
	return false
end

-- (buildPieces) a row's pieces as one string, so a piece built since draws the row again
local function piecesKey(row: Row): string
	local parts: { string } = {}
	local list: { Piece } = row.pieces or {}
	for _, piece in list do
		table.insert(parts, `{piece.icon}:{if piece.done then 1 else 0}`)
	end
	return table.concat(parts, ",")
end

-- True when `a` and `b` hold the same rows in the same order and only their `say` words differ, as when a countdown
-- ticks: the Build window then changes those words in place instead of drawing every row again (issue 822).
function BuildViewRules.sameShape(a: { Row }, b: { Row }): boolean
	if #a ~= #b then
		return false
	end
	for i, row in a do
		local other = b[i]
		if
			row.kind ~= other.kind
			or row.id ~= other.id
			or row.name ~= other.name
			or row.state ~= other.state
			or row.action ~= other.action
			or row.icon ~= other.icon
			or row.short ~= other.short
			or row.pips ~= other.pips
			or row.pipsOf ~= other.pipsOf
			or row.lockIcon ~= other.lockIcon
			or row.lockTier ~= other.lockTier
			or row.tier ~= other.tier
			or table.concat(row.lockIcons or {}, ",") ~= table.concat(other.lockIcons or {}, ",")
			or row.piece ~= other.piece
			or piecesKey(row) ~= piecesKey(other)
		then
			return false
		end
	end
	return true
end

-- "45s", "5m", "1h 30m", "8h", "1d 2h": the largest two parts, never more.
function BuildViewRules.time(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	local days = s // 86400
	local hours = (s % 86400) // 3600
	local minutes = (s % 3600) // 60
	if days > 0 then
		return if hours > 0 then `{days}d {hours}h` else `{days}d`
	elseif hours > 0 then
		return if minutes > 0 then `{hours}h {minutes}m` else `{hours}h`
	elseif minutes > 0 then
		return `{minutes}m`
	end
	return `{s % 60}s`
end

-- The build rows. `builds` is BuildRules.cleanBuilds output, `built[id]` true once built, `now` the server's time,
-- `builders` 2 with the Second Builder pass.
function BuildViewRules.builds(
	builds: { [string]: BuildRules.Build },
	built: { [string]: boolean },
	now: number,
	isOn: IsOn,
	builders: number?,
	ready: { [string]: boolean }?
): { Row }
	local out: { Row } = {}
	local readyNow: { [string]: boolean } = ready or {}
	if not isOn(BuildViewRules.BUILDS_FLAG) then
		return out
	end
	local tiers = isOn(BuildViewRules.TIER_FLAG)
	local offeredNow: { [string]: boolean } = {}
	for _, id in BuildRules.offered(isOn) do
		offeredNow[id] = true
	end
	local lines = isOn(BuildLineRules.FLAG)
	local tiersOn = lines and isOn(SpaTierRules.FLAG)
	local spaTier = SpaTierRules.tier(built)
	local counterSteps = BuildRules.counterStepsOn(isOn)
	local bitsOn = isOn(BuildViewRules.BITS_FLAG)
	local function inGame(id: string): boolean
		return offeredNow[id] == true
	end
	for _, id in BuildRules.offered(isOn) do
		local item = BuildRules.item(id, isOn)
		local chain: Chain? = (if lines then lineChainOf[id] else nil)
			or (if tiers then chainOf[id] else nil)
		if chain and BuildViewRules.chainStep(chain, built, offeredNow) ~= id then
			continue -- tierSlots: one row for the chain, at its current step
		end
		-- (spaTiers) one row for the tier ups: the next one, and the last one once every tier is built
		local tierUp = if tiersOn then SpaTierRules.up(id) else nil
		if tierUp then
			local nextUp = SpaTierRules.next(spaTier)
			if if nextUp then nextUp.id ~= id else tierUp.tier ~= SpaTierRules.MAX then
				continue
			end
		end
		if item then
			-- its own build wherever it runs (anyTwoBuilds: maybe in the Second Builder's slot), else the build
			-- that holds it back
			local running: BuildRules.Build? = BuildRules.buildOf(builds, id)
				or BuildRules.blocker(builds, item.slot, isOn, builders)
			-- (tubNow, issue 3729) an instant step neither waits for the builder nor shows a time
			local instant = BuildRules.instant(id, isOn)
			if instant and running and running.item ~= id then
				running = nil
			end
			local cost = if instant
				then `{item.price} coins`
				else `{item.price} coins · {BuildViewRules.time(item.seconds)}`
			local row: Row = {
				kind = "build",
				id = id,
				name = item.name,
				say = "",
				state = "buy",
				action = nil,
				icon = BuildViewRules.buildIcon(id),
			}
			local before = item.requires
			-- (spaTiers) a tier up: the tier it gives, its needs as the row's dots, and what it still waits for
			local up = tierUp
			local needs: { string } = item.needs or {}
			local missing: { string } = {}
			for _, need in needs do
				if not built[need] then
					table.insert(missing, need)
				end
			end
			if up then
				row.tier = up.tier
				row.needs = needs -- (issue 4872) only builds in the game: the Brush Table's line could never be ticked
			end
			if
				built[id]
				or (instant and (readyNow[id] or (running ~= nil and running.item == id)))
			then
				-- (tubNow, buildInstant) one still running or waiting for its tap from before the switch is built by the
				-- server at once
				row.state, row.say = "done", "Built"
			elseif readyNow[id] then
				-- (buildTrack, issue 1957) its time is up and it left its slot, so it is in neither list: without
				-- this the row fell back to "buy" and showed a price for a build already paid for
				row.state, row.say = "ready", BuildViewRules.READY_SAY
			elseif running and running.item == id then
				row.state, row.say =
					"running", `Ready in {BuildViewRules.time(running.endsAt - now)}`
			elseif item.tier and spaTier < item.tier then
				-- (spaTiers) a later section's row: dark, a lock and the tier's badge, no sentence
				row.state, row.say = "locked", ""
				row.lockTier = item.tier
			elseif before and not built[before] then
				local first = BuildRules.ITEMS[before]
				row.state, row.say =
					"locked", `Build the {if first then first.name else before} first`
			elseif #missing > 0 then
				-- (spaTiers) a tier up that waits for builds: a lock and their pictures, no sentence
				row.state, row.say = "locked", ""
				local icons: { string } = {}
				for index = 1, math.min(#missing, BuildViewRules.LOCK_ICONS) do
					table.insert(icons, BuildViewRules.buildIcon(missing[index]))
				end
				row.lockIcons = icons
			elseif running and (builders or 1) < 2 and isOn(BuildViewRules.BUSY_ROWS_FLAG) then
				-- (busyRows) the row as if the builder were free; its tap offers the second builder
				row.say = cost
				row.action = "Build"
				row.price = item.price
				row.busy = true
			elseif running then
				local busy = BuildRules.ITEMS[running.item]
				row.state, row.say =
					"locked", `Wait for the {if busy then busy.name else "build"} to finish`
			else
				row.say = cost
				row.action = "Build"
				row.price = item.price
			end
			-- the Build catalogue (issue 1374): what the build adds, "+2% tips" or "Looks nice"
			-- (switch bigSteps, issue 1594) with the bigger numbers when the switch is on
			local perk = CatalogueRules.perk(id, isOn(CatalogueRules.BIG_FLAG))
			-- (waitWindow) free seats stand, so a seat card sells its tips, not its seats
			local does: string? = if perk then WaitWindowRules.say(id, perk.say, isOn) else nil
			-- (counterSteps) a Counter step says the cats it lets wait first: "4 cats can wait · +10% tips"
			local places = if counterSteps then BuildRules.counterStepPlaces(id) else nil
			if places then
				local wait = BuildViewRules.placesSay(places)
				does = if does then `{wait} · {does}` else wait
			end
			-- (counterSteps) a tub adds no place on the counter now, so its line stops saying it does
			if counterSteps and does == nil and DOES[id] == TUB_DOES then
				row.does = BuildViewRules.TUB_STEPS_DOES
			elseif id == "CatHotel" and BuildRules.roomsGone(isOn) then
				row.does = BuildViewRules.HOTEL_TRIPS_DOES
			else
				row.does = does
			end
			if does and (row.state == "buy" or row.state == "done") then
				row.say = `{row.say} · {does}`
			end
			if bitsOn then
				row.bits = BuildViewRules.bitsOf(id, perk, places)
			end
			-- (buildBits) the bits and the row's dots say the step's change, so a buy row's small line keeps
			-- only its price and time: no "Tier 1 to 2", no "1 to 2 tubs"
			local hasBits = row.bits ~= nil and #row.bits > 0
			if lines then
				local line = BuildLineRules.lineOf(id)
				if line then
					row.pips, row.pipsOf = BuildLineRules.pips(line, built, inGame)
				elseif up and #needs > 0 then
					row.pips, row.pipsOf = #needs - #missing, #needs
				end
				-- a row that waits for a step of another line (or a room for its tub): dark, a lock and that
				-- step's picture, no sentence
				local other = if before then BuildLineRules.lineOf(before) else nil
				if
					row.state == "locked"
					and row.lockTier == nil
					and before
					and not built[before]
					and (line == nil or other ~= line)
				then
					row.lockIcon = BuildViewRules.buildIcon(before)
					row.say = ""
				end
			end
			-- (lockWhy, issue 3308) a row locked behind builds says what opens it beside that build's picture: "Needs
			-- Cat Hotel"; a tier up waiting on several builds says "Needs" beside their pictures
			if row.state == "locked" and row.lockTier == nil and isOn(LockWordsRules.WHY_FLAG) then
				if before and not built[before] then
					local first = BuildRules.ITEMS[before]
					row.lockIcon = row.lockIcon or BuildViewRules.buildIcon(before)
					row.say = LockWordsRules.needs(if first then first.name else before)
				elseif #missing > 0 then
					local only = if #missing == 1 then BuildRules.ITEMS[missing[1]] else nil
					row.say = LockWordsRules.needs(if only then only.name else nil)
				end
			end
			-- (buildLines) the decor (chain.own): each step is its own thing, so its own name and words stay
			local named: Chain? = if chain and not chain.own then chain else nil
			if named and named.tiers then
				-- the Counter: "Counter upgrade", "Tier 1 to 2 · 1500 coins · 30m · +4% tips"; the first buy keeps the
				-- tier's own name, and the last one built says it is the best
				local have = BuildViewRules.chainHave(named, built)
				row.name = if have == 0 then item.name else named.name
				if row.state == "done" then
					row.say = `Tier {have}, the best · {does or "Built"}`
				elseif row.state == "buy" and have > 0 and not hasBits then
					row.say = `Tier {have} to {have + 1} · {row.say}`
				elseif row.state == "running" or row.state == "ready" then
					row.say = `Tier {have + 1}: {row.say}`
				end
			elseif named then
				-- tierSlots: "Tub upgrade", "2 to 3 tubs · 1000 coins · 30m"; the last one built says it is the most
				local have = BuildViewRules.chainHave(named, built)
				row.name = named.name
				if row.state == "done" then
					row.say = `{have} {named.unit}, the most`
				elseif row.state == "buy" and not hasBits then
					row.say = `{have} to {have + 1} {named.unit} · {row.say}`
				elseif row.state == "running" or row.state == "ready" then
					row.say = `{have + 1} {named.unit}: {row.say}`
				end
			end
			table.insert(out, row)
		end
	end
	if tiersOn and isOn(BuildViewRules.PIECES_FLAG) then
		BuildViewRules.numberPieces(out, built, spaTier)
	end
	return out
end

-- (buildPieces) Numbers the rows that are pieces of the tier up after `spaTier`, and gives that tier up's row, while
-- it waits, every piece with its picture. Changes the rows in place.
function BuildViewRules.numberPieces(rows: { Row }, built: { [string]: boolean }, spaTier: number)
	local nextUp = SpaTierRules.next(spaTier)
	if nextUp == nil then
		return
	end
	local numberOf: { [string]: number } = {}
	local pieces: { Piece } = {}
	local needs: { string } = nextUp.needs
	for _, row in rows do
		if row.kind == "build" and row.id == nextUp.id then
			needs = row.needs or needs -- (spaEarly) the list the row itself goes by
		end
	end
	for index, wanted in needs do
		-- (spaEarly) Spa Level 3's Painted Counter with no Wood Counter yet: the piece is the step to build now
		local need = BuildLineRules.nextStep(wanted, built)
		numberOf[need] = index
		table.insert(pieces, {
			number = index,
			icon = BuildViewRules.buildIcon(need),
			done = built[need] == true,
			name = if BuildRules.ITEMS[need] then BuildRules.ITEMS[need].name else nil,
		})
	end
	for _, row in rows do
		if row.kind ~= "build" then
			continue
		end
		local number: number? = numberOf[row.id]
		local rowState: string = row.state
		if number ~= nil then
			if rowState ~= "done" then
				row.piece = number
			end
		elseif row.id == nextUp.id and rowState == "locked" then
			row.pieces = pieces
		end
	end
end

-- The upgrade rows: each tool on sale (owned ones say so), then the next bow tier after `bowTier` (or the best bow).
function BuildViewRules.upgrades(
	isOn: IsOn,
	owns: (id: string) -> boolean,
	bowTier: string?
): { Row }
	local out: { Row } = {}
	if not isOn(BuildViewRules.TOOLS_FLAG) then
		return out
	end
	local bitsOn = isOn(BuildViewRules.BITS_FLAG)
	-- (switch toolLevels, issue 2915) with the levels, one row a hand tool: its next level, or its top level, Yours
	local levels = isOn(ToolRules.LEVELS_FLAG)
	local fixed = levels and isOn(ToolRules.ROWS_FLAG)
	-- (switch toolsMaxed, issue 4013; Derek 2026-12-22: "bow upgrade in tools dissapeared") whatever has nothing left to
	-- buy, the bow too, is marked maxed: builtGone took a finished row that was not off the list
	local keep = isOn(ToolRules.MAXED_FLAG)
	for _, id in ToolRules.rows(isOn, owns) do
		local tool = ToolRules.TOOLS[id]
		local mine = owns(id)
		local level = if levels then tool.level else nil
		local price = ToolRules.priceOf(id, isOn)
		-- (toolRows) a fixed row: the top level owned says Maxed on its button
		local maxed = mine and (keep or (level ~= nil and fixed))
		table.insert(out, {
			kind = "tool",
			id = id,
			name = tool.name,
			say = if mine and level
				then `Level {level} · {if maxed then "Maxed" else "Yours"}`
				elseif mine then "Yours"
				elseif level then `Level {level} · {price} coins`
				else `{price} coins`,
			state = if mine then "done" else "buy",
			action = if maxed then "Maxed" elseif mine then nil else "Buy",
			icon = BuildViewRules.toolIcon(id),
			price = if mine then nil else price,
			maxed = if maxed then true else nil,
		})
	end
	if isOn(BowRules.FLAG) then
		local tier = BowRules.clean(bowTier) or BowRules.FIRST
		local bows: { [string]: boolean } = {}
		for _, each in BowRules.TIERS do
			bows[each] = true
			if each == tier then
				break
			end
		end
		local nextTier = BowRules.nextTier(bows)
		local tiers = isOn(BuildViewRules.TIER_FLAG)
		if nextTier and tiers then
			-- tierSlots: "Bow upgrade", "Tier 1 to 2 · 150 coins · +2 to +4 a cat"
			local info = BowRules.TIER[nextTier]
			local price = BowRules.priceOf(nextTier, isOn)
			local now = BowRules.TIER[tier]
			local at = table.find(BowRules.TIERS, tier) or 1
			table.insert(out, {
				kind = "bow",
				id = nextTier,
				name = "Bow upgrade",
				say = `Tier {at} to {at + 1} · {price} coins · +{now.bonus} to +{info.bonus} a cat`,
				state = "buy",
				action = "Buy",
				icon = BuildViewRules.bowIcon(nextTier),
				price = price,
				bits = if bitsOn then BuildViewRules.bowBits(now.bonus, info.bonus) else nil,
			})
		elseif tiers then
			local best = BowRules.TIER[tier]
			table.insert(out, {
				kind = "bow",
				id = tier,
				name = "Bow upgrade",
				say = `Tier {#BowRules.TIERS}, the best: +{best.bonus} a cat`,
				state = "done",
				action = if keep then "Maxed" else nil,
				maxed = if keep then true else nil,
				icon = BuildViewRules.bowIcon(tier),
				bits = if bitsOn then BuildViewRules.bowBits(best.bonus) else nil,
			})
		elseif nextTier then
			local info = BowRules.TIER[nextTier]
			local price = BowRules.priceOf(nextTier, isOn)
			table.insert(out, {
				kind = "bow",
				id = nextTier,
				name = `{info.name} bow`,
				say = `{price} coins · +{info.bonus} a cat`,
				state = "buy",
				action = "Buy",
				icon = BuildViewRules.bowIcon(nextTier),
				price = price,
			})
		else
			local best = BowRules.TIER[tier]
			table.insert(out, {
				kind = "bow",
				id = tier,
				name = `{best.name} bow`,
				say = "The best bow, yours",
				state = "done",
				action = if keep then "Maxed" else nil,
				maxed = if keep then true else nil,
				icon = BuildViewRules.bowIcon(tier),
			})
		end
		if nextTier and isOn(BuildViewRules.LOCKS_FLAG) then
			-- (toolLocks) every tier after the next one, locked behind the bow before it
			local at = table.find(BowRules.TIERS, nextTier) or #BowRules.TIERS
			for index = at + 1, #BowRules.TIERS do
				local later = BowRules.TIERS[index]
				local info = BowRules.TIER[later]
				local prior = BowRules.TIER[BowRules.TIERS[index - 1]]
				table.insert(out, {
					kind = "bow",
					id = later,
					name = `{info.name} bow`,
					-- (lockWhy) "Needs Satin bow" in place of a price it cannot be bought for yet
					say = if isOn(LockWordsRules.WHY_FLAG) and prior
						then LockWordsRules.needs(`{prior.name} bow`)
						else `{BowRules.priceOf(later, isOn)} coins · +{info.bonus} a cat`,
					state = "locked",
					action = nil,
					icon = BuildViewRules.bowIcon(later),
					lockIcon = BuildViewRules.bowIcon(BowRules.TIERS[index - 1]),
					tier = index,
					bits = if bitsOn then BuildViewRules.bowBits(info.bonus) else nil,
				})
			end
		end
	end
	return out
end

-- Cheapest first (switch buildOrder, issue 1648; Sync-Agent's dev check of 2026-12-03: the Garden at 25,000 coins
-- stood above the Cat Hotel at 1,500, in the board's fixed order). BuildViewRules.order gives the rows' places when
-- the window opens and BuildViewRules.arrange puts later redraws in those places, so nothing moves under a finger
-- while the window is open; the next open sorts again.
BuildViewRules.ORDER_FLAG = "buildOrder"

-- What keeps a row's place across redraws: its tier slot's name with tierSlots on (the slot steps through its ids),
-- else its id.
function BuildViewRules.keyOf(row: Row, tiers: boolean?): string
	local chain: Chain? = if tiers and row.kind == "build" then chainOf[row.id] else nil
	if chain then
		return chain.name
	end
	-- (toolRows) a hand tool's row keeps one key through its levels, so it keeps its place when bought
	local tool = if row.kind == "tool" then ToolRules.TOOLS[row.id] else nil
	if tool and tool.kind then
		return `tool:{tool.kind}`
	end
	return row.id
end

-- (toolRows) whether `row` is a fixed tool row: it stays where the board lists it, whatever its price or state. The
-- bow at its top tier (maxed, switch toolsMaxed) stays under the tools too.
local function fixedTool(row: Row, isOn: IsOn): boolean
	local mine = row.kind == "tool" or (row.kind == "bow" and row.maxed == true)
	return mine and isOn(ToolRules.ROWS_FLAG) and isOn(ToolRules.LEVELS_FLAG)
end

local ORDER_GROUP: { [string]: number } = { ready = 0, running = 1, buy = 2, locked = 3, done = 4 }
type Sorted = { key: string, group: number, price: number, at: number }
type Placed = { row: Row, place: number, at: number }

-- (switch buildStepOrder, issue 2497; Derek 2026-12-09: "sort upgrades menu with the order upgrade should be in") The
-- list in the order a player takes it: a running or ready build first, then the spa tier by tier, each tier's pieces
-- in the tier up's own order, then the tier up, then the rest of that tier cheapest first, then the next tier; built
-- or owned last. What can be bought now and what still waits share one group, so a later tier never jumps ahead of
-- an earlier one. The Upgrades rows (tools, bows) sort the same way: cheapest first, owned last. The piece numbers'
-- blue discs go (UI/BuildWindow): the list's order says it.
BuildViewRules.STEP_FLAG = "buildStepOrder"
local STEP_EARLY = 0 -- (hotelEarly) the Cat Hotel, the first goal of its tier
local STEP_PIECE = 0 -- + the piece's place in its tier up's needs, 1 first
local STEP_UP = 100
local STEP_REST = 200
local needAt: { [string]: number } = {}
for _, up in SpaTierRules.TIERS do
	for index, need in up.needs do
		needAt[need] = index
	end
end

-- (spaEarly, issue 4765) the first steps Spa Level 2 no longer asks for (the Wood Counter, the Waiting Chairs) and the
-- place their lines have among Spa Level 3's pieces, which still need them
local laterAt: { [string]: number } = {}
for _, need in SpaTierRules.TIERS[1].needs do
	if not table.find(SpaTierRules.EARLY.needs, need) then
		local line = BuildLineRules.lineOf(need)
		for index, later in SpaTierRules.TIERS[2].needs do
			if line and table.find(line.ids, later) then
				laterAt[need] = index
			end
		end
	end
end

-- (buildStepOrder) where a waiting row stands: its spa tier section, then its rank inside it. `early` true while the
-- spa still waits for Spa Level 2.
local function stepOf(row: Row, isOn: IsOn, early: boolean): (number, number)
	if row.kind ~= "build" or not isOn(SpaTierRules.FLAG) then
		return SpaTierRules.FIRST, STEP_REST
	end
	local section = SpaTierRules.opensAt(row.id)
	local later = laterAt[row.id]
	if later and isOn(SpaTierRules.EARLY_FLAG) then
		-- (spaEarly) below Spa Level 2 until that is built, then with Spa Level 3's pieces, so the Cat Hotel leads
		if early then
			return section, STEP_REST
		end
		return section + 1, STEP_PIECE + later
	end
	if SpaTierRules.up(row.id) then
		return section, STEP_UP
	end
	if isOn(BuildLineRules.EARLY_FLAG) then
		-- (hotelEarly, issue 4000) the Cat Hotel leads its tier, and a hotel room never stands above the tier that opens
		-- the hotel: "Hotel rooms, Needs Cat Hotel" was the first row, with the hotel's own row far below it
		if BuildLineRules.EARLY_ROOMS[row.id] then
			return section, STEP_EARLY
		end
		local item: BuildRules.Item? = BuildRules.ITEMS[row.id]
		while item and item.requires do
			if BuildLineRules.EARLY_ROOMS[item.requires] then
				return math.max(section, SpaTierRules.opensAt(item.requires)), STEP_REST
			end
			item = BuildRules.ITEMS[item.requires]
		end
	end
	local at = needAt[row.id]
	return section, if at then STEP_PIECE + at else STEP_REST
end

-- (buildStepOrder) a row's coins: its price, the build's, the tool's or the bow tier's
local function priceOf(row: Row, isOn: IsOn): number
	if row.price then
		return row.price
	elseif row.kind == "build" then
		local item = BuildRules.item(row.id, isOn)
		return if item then item.price else 0
	elseif row.kind == "tool" then
		return ToolRules.priceOf(row.id, isOn)
	elseif row.kind == "bow" then
		return BowRules.priceOf(row.id, isOn)
	end
	return 0
end

type Stepped = {
	key: string,
	group: number,
	section: number,
	rank: number,
	price: number,
	at: number,
}

local function stepKeys(rows: { Row }, isOn: IsOn): { string }
	local tiers = isOn(BuildViewRules.TIER_FLAG)
	local list: { Stepped } = {}
	local early = false
	for _, row in rows do
		if row.kind == "build" and row.id == SpaTierRules.EARLY.id and row.state ~= "done" then
			early = true
		end
	end
	for index, row in rows do
		local group = ORDER_GROUP[row.state] or 4
		if group == 3 or fixedTool(row, isOn) then
			group = 2
		end
		local section, rank = SpaTierRules.FIRST, STEP_REST
		local price = 0
		if group == 2 and not fixedTool(row, isOn) then
			section, rank = stepOf(row, isOn, early)
			price = priceOf(row, isOn)
		end
		list[index] = {
			key = BuildViewRules.keyOf(row, tiers),
			group = group,
			section = section,
			rank = rank,
			price = price,
			at = index,
		}
	end
	table.sort(list, function(a: Stepped, b: Stepped): boolean
		if a.group ~= b.group then
			return a.group < b.group
		elseif a.section ~= b.section then
			return a.section < b.section
		elseif a.rank ~= b.rank then
			return a.rank < b.rank
		elseif a.price ~= b.price then
			return a.price < b.price
		end
		return a.at < b.at
	end)
	local keys: { string } = {}
	for index, entry in list do
		keys[index] = entry.key
	end
	return keys
end

-- The rows' keys in the order the list shows them: a running build first, then what can be built now, cheapest
-- first, then what still waits on something, cheapest first, then what is built or owned. Ties, and the first and
-- last groups, keep the order the rows came in (the board's). With buildStepOrder on, the step order above.
function BuildViewRules.order(rows: { Row }, isOn: IsOn): { string }
	if isOn(BuildViewRules.STEP_FLAG) then
		return stepKeys(rows, isOn)
	end
	local tiers = isOn(BuildViewRules.TIER_FLAG)
	local list: { Sorted } = {}
	for index, row in rows do
		local group = ORDER_GROUP[row.state] or 4
		local price = 0
		if fixedTool(row, isOn) then
			group = 2
		elseif group == 2 or group == 3 then
			local item = if row.kind == "build" then BuildRules.item(row.id, isOn) else nil
			price = row.price or (if item then item.price else 0)
		end
		list[index] =
			{ key = BuildViewRules.keyOf(row, tiers), group = group, price = price, at = index }
	end
	table.sort(list, function(a: Sorted, b: Sorted): boolean
		if a.group ~= b.group then
			return a.group < b.group
		elseif a.price ~= b.price then
			return a.price < b.price
		end
		return a.at < b.at
	end)
	local keys: { string } = {}
	for index, entry in list do
		keys[index] = entry.key
	end
	return keys
end

-- `rows` in the places `order` gave their keys (BuildViewRules.order, taken when the window opened). A row whose
-- key is not in it (a build that came on sale since) goes after the others, in the order it came. A new list; the
-- rows themselves are the same tables.
function BuildViewRules.arrange(rows: { Row }, order: { string }, isOn: IsOn): { Row }
	local tiers = isOn(BuildViewRules.TIER_FLAG)
	local place: { [string]: number } = {}
	for index, key in order do
		if place[key] == nil then
			place[key] = index
		end
	end
	local list: { Placed } = {}
	for index, row in rows do
		list[index] = {
			row = row,
			place = place[BuildViewRules.keyOf(row, tiers)] or (#order + index),
			at = index,
		}
	end
	table.sort(list, function(a: Placed, b: Placed): boolean
		if a.place ~= b.place then
			return a.place < b.place
		end
		return a.at < b.at
	end)
	local out: { Row } = {}
	for index, entry in list do
		out[index] = entry.row
	end
	return out
end

-- (switch buildPark, issue 1939) The Build window's one line for the parked builds a save owns: "Old builds: +10%
-- tips on wet cats, Heart bars last 15% longer". Their models are gone from the spa, their bonuses stay, and this
-- line says so. Nil with the switch off or none built.
BuildViewRules.OLD_LEAD = "Old builds: "

function BuildViewRules.oldBuilds(built: { [string]: boolean }, isOn: IsOn): string?
	if not isOn(BuildLineRules.PARK_FLAG) then
		return nil
	end
	local big = isOn(CatalogueRules.BIG_FLAG)
	local says: { string } = {}
	for _, id in BuildRules.IDS do
		if built[id] == true and BuildLineRules.parked(id) and BuildRules.shown(id, isOn) then
			local perk = CatalogueRules.perk(id, big)
			if perk then
				table.insert(says, perk.say)
			end
		end
	end
	if #says == 0 then
		return nil
	end
	return BuildViewRules.OLD_LEAD .. table.concat(says, ", ")
end

-- Marks each "buy" row the player cannot afford with `coins` (short = true, shown grey; the server still says why on
-- a press) and returns the same list. Issue 825: anything the player cannot afford is grey (ui-review).
function BuildViewRules.markShort(rows: { Row }, coins: number): { Row }
	for _, row in rows do
		local price: number? = row.price
		row.short = if row.state == "buy" and price ~= nil and coins < price then true else nil
	end
	return rows
end

return BuildViewRules
