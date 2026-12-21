--!strict
-- HelperTabRules: the Helpers window's two tabs, Helpers and Your tub (switch helperTabs, issue 2218; Design-Agent's
-- spec features/helper-tabs.md, issue 2214), off by default. Your tub is a second view of the Tub look line the Build
-- window already sells (BuildRules TubLook1 to 4): five cards (tin, then the four steps) and one button for the next
-- step. Every number comes from BuildRules, CatalogueRules and BuildLineRules, and the button's state from the same
-- BuildViewRules row the Build window draws, so the two can never disagree. No Robux, no new remote, no save field.
-- Pure, so tests/specs/HelperTabRules.spec.luau covers it.
local BuildRules = require(script.Parent:WaitForChild("BuildRules"))
local BuildViewRules = require(script.Parent:WaitForChild("BuildViewRules"))
local CatalogueRules = require(script.Parent:WaitForChild("CatalogueRules"))
local SpaTierRules = require(script.Parent:WaitForChild("SpaTierRules"))
local TubLookRules = require(script.Parent:WaitForChild("TubLookRules"))

local HelperTabRules = {}

HelperTabRules.FLAG = "helperTabs"
-- (tubInBuild, issue 2349; Derek 2026-12-08: the Tub goes into the Build menu) Your tub is a tab of the Build window
-- (BuildTabRules.TUB) instead of the Helpers window's; it needs helperTabs on too
HelperTabRules.BUILD_FLAG = "tubInBuild"
HelperTabRules.HELPERS = "Helpers"
HelperTabRules.TUB = "Your tub"
HelperTabRules.ORDER = table.freeze({ HelperTabRules.HELPERS, HelperTabRules.TUB })
HelperTabRules.IDS = TubLookRules.IDS
HelperTabRules.HELPERS_ICON = "Helpers" -- the Helpers HUD picture
-- The tin card's picture (Model's tin tubs, PR 2221; Icons falls back to its glyph while the id cannot load)
HelperTabRules.TIN_ICON = "ShopBuildTubLook0"

type IsOn = (flag: string) -> boolean

-- A card's state: "now" the look the tubs have (a tick and a gold ring), "built" an earlier step (a tick), "next"
-- the first step not built and open (its price), "later" an open step after it (its price, greyed a little),
-- "running" being built (the time left), "ready" built and waiting for its tap, "lockedTier" waiting for a spa tier
-- (a lock and the tier badge), "lockedBuild" waiting for another build, the Third Tub (a lock and its picture).
export type Card = {
	id: string?, -- the BuildRules id; nil for tin
	name: string, -- "Tin", "Wood", ...
	icon: string, -- an Icons name
	pay: number?, -- what the step pays on a hand wash, 0.1 for +10%; nil for tin
	price: number?,
	state: string,
	left: number?, -- seconds left while running
	lockTier: number?,
	lockIcon: string?,
}

-- The button's state: "go" green (buy now), "short" grey (not enough coins), "busy" grey (the builder is working),
-- "locked" grey (a lock and the tier badge or the build's picture), "running" a bar with the time left, "ready" a
-- full bar (the pill finishes it), "done" every step built (a big tick).
export type Button = {
	state: string,
	id: string?, -- the step it acts on
	name: string?,
	price: number?,
	pay: number?,
	seconds: number?, -- the step's build time
	left: number?, -- seconds left while running
	lockTier: number?,
	lockIcon: string?,
}

export type View = {
	cards: { Card },
	look: string, -- the look the tubs have now: "Tin", "Wood", ...
	pay: number, -- what that look pays (0 for tin): the best step built, never a sum
	button: Button,
	dot: boolean, -- the Your tub tab's dot: the next step can be bought right now
	tabIcon: string, -- the Your tub tab's picture: the look the tubs have now
}

-- Whether the strip shows: the switch on and the Tub look line in the game.
function HelperTabRules.shows(isOn: IsOn): boolean
	return isOn(HelperTabRules.FLAG) and BuildRules.shown(HelperTabRules.IDS[1], isOn)
end

-- (tubInBuild) Where Your tub shows: the Helpers window's tabs, or the Build window's.
function HelperTabRules.inHelpers(isOn: IsOn): boolean
	return HelperTabRules.shows(isOn) and not isOn(HelperTabRules.BUILD_FLAG)
end

function HelperTabRules.inBuild(isOn: IsOn): boolean
	return HelperTabRules.shows(isOn) and isOn(HelperTabRules.BUILD_FLAG)
end

-- The tab the window opens on: always Helpers (no memory of the last tab).
function HelperTabRules.opening(): string
	return HelperTabRules.HELPERS
end

-- The tab to show: `wanted` when it is a tab and the strip shows, else Helpers.
function HelperTabRules.pick(wanted: string?, shows: boolean): string
	if shows and wanted == HelperTabRules.TUB then
		return HelperTabRules.TUB
	end
	return HelperTabRules.HELPERS
end

local function iconOf(step: number): string
	return BuildViewRules.buildIcon(HelperTabRules.IDS[step])
end

local function payOf(id: string, isOn: IsOn): number?
	local perk = CatalogueRules.perk(id, isOn(CatalogueRules.BIG_FLAG))
	return if perk then perk.pay else nil
end

-- The step of the line `rows` shows (BuildViewRules.builds, one row for the line at its next step).
local function lineRow(rows: { BuildViewRules.Row }): BuildViewRules.Row?
	for _, row in rows do
		if row.kind == "build" and table.find(HelperTabRules.IDS, row.id) then
			return row
		end
	end
	return nil
end

-- The button, from the Build window's row for the line (`row`, already through markShort).
local function buttonOf(
	row: BuildViewRules.Row?,
	isOn: IsOn,
	builds: { [string]: BuildRules.Build },
	now: number
): Button
	if row == nil then
		return { state = "done" }
	end
	local item = BuildRules.item(row.id, isOn)
	local button: Button = {
		state = "done",
		id = row.id,
		name = if item then item.name else row.name,
		price = if item then item.price else row.price,
		pay = payOf(row.id, isOn),
		seconds = if item then item.seconds else nil,
	}
	if row.state == "done" then
		button.state = "done"
	elseif row.state == "buy" then
		button.state = if row.busy == true
			then "busy"
			elseif row.short == true then "short"
			else "go"
	elseif row.state == "running" then
		button.state = "running"
		for _, build in builds do
			if build.item == row.id then
				button.left = math.max(0, build.endsAt - now)
			end
		end
	elseif row.state == "ready" then
		button.state, button.left = "ready", 0
	elseif row.lockTier or row.lockIcon or row.lockIcons then
		button.state = "locked"
		button.lockTier = row.lockTier
		button.lockIcon = row.lockIcon or (if row.lockIcons then row.lockIcons[1] else nil)
	else
		-- locked with no lock picture: it waits for the one builder (busyRows off)
		button.state = "busy"
	end
	return button
end

-- What the Your tub tab shows. `rows` is the Build window's build rows (BuildViewRules.builds through markShort),
-- `built`, `builds`, `ready` and `now` the same state the Build window drew them from.
function HelperTabRules.view(
	rows: { BuildViewRules.Row },
	built: { [string]: boolean },
	builds: { [string]: BuildRules.Build },
	ready: { [string]: boolean },
	now: number,
	isOn: IsOn
): View
	-- (tubNow, issue 3729) a tub look still running from before the switch is built by the server at once: drawn
	-- as built, never as a bar
	local seen = built
	for _, build in builds do
		if not built[build.item] and BuildRules.instant(build.item, isOn) then
			if seen == built then
				seen = table.clone(built)
			end
			seen[build.item] = true
		end
	end
	built = seen
	local look = TubLookRules.look(built)
	local best = 0
	for step, id in HelperTabRules.IDS do
		if built[id] then
			best = step
		end
	end
	local tiersOn = isOn(SpaTierRules.FLAG)
	local spaTier = SpaTierRules.tier(built)
	local cards: { Card } = {
		{
			id = nil,
			name = TubLookRules.START,
			icon = HelperTabRules.TIN_ICON,
			state = if best == 0 then "now" else "built",
		},
	}
	local nextFound = false
	for step, id in HelperTabRules.IDS do
		local item = BuildRules.item(id, isOn)
		local card: Card = {
			id = id,
			name = TubLookRules.LOOKS[step],
			icon = iconOf(step),
			pay = payOf(id, isOn),
			price = if item then item.price else nil,
			state = "later",
		}
		local running: BuildRules.Build? = nil
		for _, build in builds do
			if build.item == id then
				running = build
			end
		end
		local requires = if item then item.requires else nil
		if built[id] then
			card.state = if step == best then "now" else "built"
		elseif ready[id] then
			card.state, card.left = "ready", 0
			nextFound = true
		elseif running then
			card.state, card.left = "running", math.max(0, running.endsAt - now)
			nextFound = true
		elseif tiersOn and item and item.tier and spaTier < item.tier then
			card.state, card.lockTier = "lockedTier", item.tier
			nextFound = true
		elseif
			requires
			and not built[requires]
			and not table.find(HelperTabRules.IDS, requires)
		then
			card.state, card.lockIcon = "lockedBuild", BuildViewRules.buildIcon(requires)
			nextFound = true
		elseif not nextFound then
			card.state = "next"
			nextFound = true
		end
		table.insert(cards, card)
	end
	local button = buttonOf(lineRow(rows), isOn, builds, now)
	local lastPay = payOf(HelperTabRules.IDS[best] or "", isOn)
	return {
		cards = cards,
		look = look,
		pay = if best > 0 then lastPay or 0 else 0,
		button = button,
		dot = button.state == "go",
		tabIcon = if best > 0 then iconOf(best) else HelperTabRules.TIN_ICON,
	}
end

-- "+10%": a step's pay as the digits beside the coin picture.
function HelperTabRules.percent(pay: number): string
	return `+{math.floor(pay * 100 + 0.5)}%`
end

-- "40,000": a price with its thousands split, so a long one reads at a glance.
function HelperTabRules.digits(n: number): string
	local text = tostring(math.floor(n))
	local out = text
	repeat
		local before = out
		out = string.gsub(out, "^(-?%d+)(%d%d%d)", "%1,%2")
	until out == before
	return out
end

-- The line under the cards: "Wood tubs: +10% for every cat you wash" (the coin picture goes before the digits), or
-- "Tin tubs" alone.
function HelperTabRules.lookLine(view: View): (string, string?)
	if view.pay <= 0 then
		return `{view.look} tubs`, nil
	end
	return `{view.look} tubs:`, `{HelperTabRules.percent(view.pay)} for every cat you wash`
end

-- The small line under the button on tall screens, after "Then" and the coin picture: "+15%. Takes 5m to build." for
-- the step the button acts on; nil when there is nothing left to buy.
function HelperTabRules.thenLine(button: Button): string?
	local pay, seconds = button.pay, button.seconds
	if button.state == "done" or button.state == "running" or button.state == "ready" then
		return nil
	end
	if pay == nil or seconds == nil then
		return nil
	end
	if seconds <= 0 then
		return `{HelperTabRules.percent(pay)}.` -- (tubNow) bought at once: no time to say
	end
	return `{HelperTabRules.percent(pay)}. Takes {BuildViewRules.time(seconds)} to build.`
end

return HelperTabRules
