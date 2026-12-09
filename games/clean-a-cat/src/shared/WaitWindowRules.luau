--!strict
-- WaitWindowRules: the walk-in spa's waiting area under the left front window (switch waitWindow, issue 2535). Derek
-- on dev, 2026-12-09, of the white window seat with four pink cushions left of the door: "remove from the spa
-- whatever this is and move the waiting area for customers who are waiting for the cats to be done to that side",
-- and "make sure at least waiting chairs equivalent of tubs that can be in use ... 1 helper 2 chairs you and the
-- helper 2 helpers 3 chairs and 3 helpers 4 chairs for all 4 tubs".
--
-- The seat was the display window of the `strays` residents (WindowController), which pets replaced; strays stays
-- off. With the switch on, on a walk-in plot (spaInside), PlotService:
--   * takes the window seat (REMOVE) out of the plot and places no cushions (SKIP_PROPS);
--   * lays a wainscot strip (FILL) where the seat hid the wall, the same panel, skirting and rail as the pieces
--     either side of it, so the front wall reads as one;
--   * moves the plot's SpotWaitSeats Attachment under that window (the WaitSeats builds stand there, CatalogueService)
--     and SpotMascot, Suds's bed, to where the seats stood right of the door, since the Covered Bench is as wide as
--     the wall from the side wall to the door.
-- And CatalogueService always stands a WaitSeats model with at least one seat for every cat that can be washed at
-- once: the player's own tub and one for each hired helper (leastTier). A bigger built tier stands as built; the
-- tips stay with the built tier only (CatalogueRules.perks reads the save, not the world).
-- Pure, so tests/specs/WaitWindowRules.spec.luau covers it.
local CatalogueRules = require(script.Parent:WaitForChild("CatalogueRules"))

local WaitWindowRules = {}

WaitWindowRules.FLAG = "waitWindow"
WaitWindowRules.SEATS_FLAG = "waitSeats" -- WaitAreaRules.SEATS_FLAG: the seats themselves
WaitWindowRules.SEATS_SPOT = "SpotWaitSeats"
WaitWindowRules.SEATS_PREFIX = "WaitSeats" -- the WaitSeats1 to TIERS build ids
WaitWindowRules.TIERS = 3 -- WaitSeats1 has 2 seats, WaitSeats2 3, WaitSeats3 4

-- The plot's parts that go, by name (Model-Agent's CleanACat_Area_SpaPlotInside: the white seat under the window).
WaitWindowRules.REMOVE = table.freeze({ "CleanACat_Area_SpaPlotInside_WindowSeat" }) :: { string }
-- The fixed props not placed (SpaLayout.PROPS): the window seat's cushions.
WaitWindowRules.SKIP_PROPS = table.freeze({
	Cushion1 = true,
	Cushion2 = true,
	Cushion3 = true,
	Cushion4 = true,
}) :: { [string]: boolean }

export type Spot = { position: Vector3, yaw: number }

-- The moved Attachments, in the plot's pivot frame as SpaLayout's tables (y is the height over the pivot, the floor
-- top is 0.5; yaw turns the front, -Z, about Y). Measured on the model, 2026-12-09: the window is x -23 to -12.4,
-- the side wall's inner face x -23.8, the front wall's wainscot face z -15.82 and its curtains' z -15.75. The Covered
-- Bench (WaitSeats3) spans 6.61 to its back-left and 7.3 to its side table, 1.64 in front and 2.04 behind its pivot,
-- so at this pivot it is x -23.2 to -9.3 and z -15.65 to -11.96: clear of both walls and the doorway (x -9 to -1).
-- Suds's bed (2.2 across) goes where the seats stood, right of the door, looking at the first tub (5, 17).
WaitWindowRules.SPOTS = table.freeze({
	SpotWaitSeats = { position = Vector3.new(-16.6, 0.5, -13.6), yaw = math.pi },
	SpotMascot = { position = Vector3.new(12, 0.5, -14), yaw = math.rad(167) },
}) :: { [string]: Spot }

-- The wainscot strip under the window, in the plot's pivot frame: copies of the band pieces at its ends (panel,
-- skirting, rail), stretched from the side band (x -23) to the door band (x -12.4). Colours are those pieces'.
export type Piece = { name: string, position: Vector3, size: Vector3, color: Color3 }
WaitWindowRules.FILL_NAME = "CleanACat_Area_SpaPlotInside_Bands"
WaitWindowRules.FILL = table.freeze({
	{
		name = "Panel",
		position = Vector3.new(-17.7, 1.75, -15.92),
		size = Vector3.new(10.6, 2.5, 0.2),
		color = Color3.new(0.6588, 0.902, 0.8118),
	},
	{
		name = "Skirting",
		position = Vector3.new(-17.7, 0.71, -15.89),
		size = Vector3.new(10.6, 0.437, 0.288),
		color = Color3.new(0.5608, 0.8275, 0.7569),
	},
	{
		name = "Rail",
		position = Vector3.new(-17.7, 3.08, -15.88),
		size = Vector3.new(10.6, 0.26, 0.3),
		color = Color3.new(1, 0.9765, 0.949),
	},
}) :: { Piece }

-- Whether the window waiting area is in: a walk-in plot (`inside`) with the switch on.
function WaitWindowRules.on(inside: boolean, isOn: (string) -> boolean): boolean
	return inside and isOn(WaitWindowRules.FLAG)
end

-- The smallest WaitSeats tier with a seat for every cat washed at once: the player's own and one for each of
-- `helpers` hired helpers. 0 or 1 helper is WaitSeats1 (2 seats), 2 is WaitSeats2 (3), 3 or more WaitSeats3 (4).
function WaitWindowRules.leastTier(helpers: number): number
	local whole = if helpers == helpers then math.floor(helpers) else 0
	return math.clamp(whole, 1, WaitWindowRules.TIERS)
end

-- The tier in a WaitSeats placement's key ("WaitSeats2_SpotWaitSeats" is 2), or nil for any other key.
function WaitWindowRules.tierOf(key: string): number?
	local digits = string.match(key, `^{WaitWindowRules.SEATS_PREFIX}(%d+)_`)
	return if digits then tonumber(digits) else nil
end

-- `want` (CatalogueRules.placements) with a WaitSeats model of at least leastTier(helpers): a smaller built tier
-- is swapped for it, a missing one added; a bigger one stays. A new list; `want` is left alone.
function WaitWindowRules.withSeats(
	want: { CatalogueRules.Placement },
	helpers: number
): { CatalogueRules.Placement }
	local least = WaitWindowRules.leastTier(helpers)
	local out: { CatalogueRules.Placement } = {}
	local best = 0
	for _, entry in want do
		local tier = WaitWindowRules.tierOf(entry.key)
		if tier then
			best = math.max(best, tier)
			if tier < least then
				continue
			end
		end
		table.insert(out, entry)
	end
	if best < least then
		local id = `{WaitWindowRules.SEATS_PREFIX}{least}`
		local place = CatalogueRules.PLACES[id]
		if place then
			table.insert(out, {
				key = `{id}_{WaitWindowRules.SEATS_SPOT}`,
				model = place.model,
				spot = WaitWindowRules.SEATS_SPOT,
			})
		end
	end
	return out
end

-- (Review-QA on PR 2556) With free seats standing, a WaitSeats card must not sell seats the player already has: the
-- Build window's "what it does" line for `id` drops its "N seats, " part and says what buying adds, the tips. A line
-- with no tips left says SEATS_SAY. Other ids and the switch off (or not the walk-in spa) keep `say`.
WaitWindowRules.SEATS_SAY = "Comfier seats for waiting owners"
WaitWindowRules.INSIDE_FLAG = "spaInside" -- SpaLayout.INSIDE_FLAG
function WaitWindowRules.say(id: string, say: string, isOn: (string) -> boolean): string
	if
		string.sub(id, 1, #WaitWindowRules.SEATS_PREFIX) ~= WaitWindowRules.SEATS_PREFIX
		or not (isOn(WaitWindowRules.FLAG) and isOn(WaitWindowRules.INSIDE_FLAG))
	then
		return say
	end
	local tips = string.match(say, "(%+%d+%% tips)")
	return if tips then `Comfier seats, {tips}` else WaitWindowRules.SEATS_SAY
end

-- A spot's CFrame on a plot whose pivot is `pivot`.
function WaitWindowRules.frame(pivot: CFrame, spot: Spot): CFrame
	return pivot * CFrame.new(spot.position) * CFrame.Angles(0, spot.yaw, 0)
end

return table.freeze(WaitWindowRules)
