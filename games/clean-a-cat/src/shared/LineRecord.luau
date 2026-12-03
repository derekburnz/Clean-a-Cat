--!strict
-- LineRecord: a customer at a door as data, not as a model (switch localCustomers, issue 1579).
--
-- Derek, 2026-12-03, with a phone screenshot from dev of a customer's leg standing a step away from its body:
-- "MASSIVE ISSUES WITH CUSTOMER MODELS STILL look into the 2 cat cafe repos and see how they do it and completely
-- rework all our walking/animations/models".
--
-- Why they came apart: the server built each customer (FigureService) and parented some 40 instances under the plot.
-- A device gets a new tree parent first, and a big one over more than one frame; CustomerWalkController started the
-- walk with PivotTo the moment the figure's tag arrived, which moves only the parts that are there yet. A leg, an arm
-- or the carrier that arrived a frame later stayed where the server built it, and every later PivotTo carried that
-- gap along. Cat Cafe never had it: there each device clones its customers from ReplicatedStorage in one go, and the
-- server holds no customer parts (Roblox-Asset-Library, guides/customers-in-one-piece.md).
--
-- With the switch on, FigureService writes one record per customer into the plot's FOLDER instead of a model: a
-- Configuration with the same attributes a figure carries today (LineLook, LinePlace, CatKind, WalkTo, WalkAt,
-- WalkFile, HeartFill, LineLeaving), plus the ones below that say what to build and where. Its cat on the counter is a
-- child Configuration named CounterRules.CAT_NAME with the attributes that cat's model carries today.
-- Controllers/CustomerLineController builds the same figure tree as before on each device, whole, in the plot's
-- FIGURES folder (which only that device has), copies the attributes across and keeps them in step. Every reader of a
-- figure (the walk, the poses, the crate, the cards, the take prompt) then works as before on a model that no server
-- write and no late piece can split.
-- Pure, so tests/specs/LineRecord.spec.luau covers it.

local LineRecord = {}

LineRecord.FLAG = "localCustomers"
-- (issue 1579, step two) With this on as well, a record names Model-Agent's flat CleanACat_NPC_Townsfolk_<Name>
-- (every part a direct child) instead of the jointed model. The device builds it the same way, and then Spa/FlatFigures
-- draws it with Motion-FX's Effects/CustomerFigure: every part laid out from one ground frame in one write each
-- frame, so nothing moves the model and nothing turns a joint. Only read while localCustomers is on.
LineRecord.FLAT_FLAG = "flatCustomers"

LineRecord.FOLDER = "CustomerLine" -- the server's records, under a plot
LineRecord.FIGURES = "Customers" -- the device's figures, under the same plot (the server's folder's old name)
LineRecord.TAG = "CleanACatLineRecord" -- CollectionService tag on every record

-- On a record. None of these is copied onto the figure.
LineRecord.ASSET = "LineAsset" -- string: the customer's model in ReplicatedStorage.Assets
LineRecord.PARTS = "LineParts" -- number: how many descendants that model has on the server
LineRecord.SPOT = "LineSpot" -- CFrame: where the customer is put (where a walk starts)
LineRecord.CARRIER = "LineCarrier" -- string?: the carrier's model, nil with none
LineRecord.CARRIER_PARTS = "LineCarrierParts"
LineRecord.CARRIER_CAT = "LineCarrierCat" -- string?: the model of the cat inside the carrier, nil for an empty one
LineRecord.CARRIER_CAT_PARTS = "LineCarrierCatParts"
LineRecord.HAS_CAT = "LineHasCat" -- true while the record has a cat Configuration (below) for the cat on the counter
LineRecord.SPARE_GONE = "LineSpareGone" -- true once the carrier's own cat is taken out (carrierOneCat)
LineRecord.DIRT = "LineDirt" -- number?: the dirt level the customer's cats are trimmed to (counterDirt)
LineRecord.CALM = "LineCalm" -- true once the customer leaves: their cats' idle marks are cleared

-- On a record's cat Configuration. None of these is copied onto the cat.
LineRecord.CAT_ASSET = "CatAsset" -- string: the cat's model
LineRecord.CAT_PARTS = "CatParts"
LineRecord.CAT_AT = "CatAt" -- CFrame: where the cat is put when built (it rides to the counter with its customer)
LineRecord.CAT_PACKED = "CatPacked" -- true once its leaving customer has it back in the carrier

LineRecord.WAIT_SECONDS = 20 -- how long a device waits for a model still arriving before it builds with what is there
LineRecord.HANDOVER_SECONDS = 0.15 -- a cat handed to a helper stays this long, so the server's copy is there first
LineRecord.GONE_NAME = "HandedCat" -- what the device calls that cat meanwhile, so no card or prompt finds it

local INTERNAL: { [string]: boolean } = {
	[LineRecord.ASSET] = true,
	[LineRecord.PARTS] = true,
	[LineRecord.SPOT] = true,
	[LineRecord.CARRIER] = true,
	[LineRecord.CARRIER_PARTS] = true,
	[LineRecord.CARRIER_CAT] = true,
	[LineRecord.CARRIER_CAT_PARTS] = true,
	[LineRecord.HAS_CAT] = true,
	[LineRecord.SPARE_GONE] = true,
	[LineRecord.DIRT] = true,
	[LineRecord.CALM] = true,
	[LineRecord.CAT_ASSET] = true,
	[LineRecord.CAT_PARTS] = true,
	[LineRecord.CAT_AT] = true,
	[LineRecord.CAT_PACKED] = true,
}

-- Whether attribute `name` of a record (or of its cat) goes onto the figure (or the cat) as it is.
function LineRecord.copied(name: string): boolean
	return INTERNAL[name] ~= true
end

-- Whether a model with `have` descendants on this device is all there, when the server counted `need`. A record
-- with no count (an older server) is taken as whole.
function LineRecord.whole(have: number, need: unknown): boolean
	if type(need) ~= "number" or need ~= need then
		return true
	end
	return have >= need
end

-- A CFrame attribute, or nil for anything else.
function LineRecord.frame(value: unknown): CFrame?
	return if typeof(value) == "CFrame" then value :: CFrame else nil
end

-- A string attribute that names something, or nil.
function LineRecord.name(value: unknown): string?
	return if type(value) == "string" and value ~= "" then value else nil
end

return table.freeze(LineRecord)
