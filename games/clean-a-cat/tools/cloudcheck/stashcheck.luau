--!nocheck
--[[
	stashcheck.luau (issues 4354, 4355 and 4393), run by stashcheck.mjs with the game's own models and dev's switches.

	The server's own AssetStashService, PlotService, StationService and TownMapService run as in Main.server.luau.
	  server:<name>  a model only the server clones is not in ReplicatedStorage.Assets once Init has run, nor later
	  stands:<what>  the street or town, every spa plot and the winter layer stand in Workspace, whole
	  prop:<name>    every town stand whose switches are on stands on the square, whole, with its snow while winter is on
	  need:<kind>    a stashed cat asked for by a save, a roll or FigureService's way comes back with every model it has
	  index          a cat that is only in a save's Cat Index stays in the stash; the VIP Room's look-up still finds it
	  old:<hour>     after hours of six players' customers, rolled by CatRules, no more cats are out than were rolled in
	                 the last BACK_AFTER seconds and a little (KEEP), whatever the server's age
	  missing        never, at any minute, a cat in play without its models in Assets
	Prints "CHECK <key>" for every check, "FAIL <key> <what>" and NOTE lines with the numbers.
]]
local UIShim, log, HOURS = ...
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local function need(path: string): any
	return UIShim.require(path)
end
local AssetStashRules = need("ReplicatedStorage.Shared.AssetStashRules")
local CatRules = need("ReplicatedStorage.Shared.CatRules")
local LiveFlags = need("ReplicatedStorage.Shared.LiveFlags")
local SpaLayout = need("ReplicatedStorage.Shared.SpaLayout")

local PLAYERS = 6
local LINE = 4 -- cats each player has out at once: the line and the tub
local WASH_SECONDS = 90 -- a new customer for each player this often (LiveOps' busiest players take one in 40 to 90 s)
local STEP = 30
local KEEP = 12 -- cats over those of the last BACK_AFTER seconds: three a minute go back

local lines: { string } = {}
local function out(s: string)
	table.insert(lines, s)
	OUT = table.concat(lines, "\n")
end
local function check(key: string, ok: boolean, what: string)
	out(`CHECK {key}`)
	if not ok then
		out(`FAIL {key} {what}`)
	end
end

local assets = ReplicatedStorage:FindFirstChild("Assets")
assert(assets, "ReplicatedStorage.Assets is missing")

-- every model as the place file has it, before any service ran
local partsOf: { [string]: number } = {}
local kindModels: { [string]: { string } } = {}
local function countParts(root): number
	local n = 0
	for _, item in root:GetDescendants() do
		if item:IsA("BasePart") then
			n += 1
		end
	end
	return n
end
for _, child in assets:GetChildren() do
	partsOf[child.Name] = countParts(child)
	local group = AssetStashRules.groupOf(child.Name)
	if group and AssetStashRules.isCatKind(group) then
		kindModels[group] = kindModels[group] or {}
		table.insert(kindModels[group], child.Name)
	end
end
local function heldParts(): (number, number)
	local n, kinds = 0, 0
	local seen = {}
	for _, child in assets:GetChildren() do
		n += partsOf[child.Name] or 0
		local group = AssetStashRules.groupOf(child.Name)
		if group and AssetStashRules.isCatKind(group) and not seen[group] then
			seen[group] = true
			kinds += 1
		end
	end
	return n, kinds
end
local whole = heldParts()

local SERVICES = "ServerScriptService.Server.Services."
local NAMES = { "PlotService", "AssetStashService", "StationService", "TownMapService" }
local services: { [string]: any } = {}
for _, name in NAMES do
	services[name] = need(SERVICES .. name)
end
for _, name in NAMES do
	if services[name].Init then
		services[name].Init(services)
	end
end
local Stash = services.AssetStashService
local first = heldParts()
out(`NOTE {whole} parts in the place file's Assets, {first} for the first player to join`)

for _, name in NAMES do
	if services[name].Start then
		task.spawn(function()
			local ok, why = pcall(services[name].Start)
			if not ok then
				out(`CHECK ERROR {name}.Start: {why}`)
			end
		end)
	end
end
-- a save that loads before the switches' first read, when stashMore reads as off
local MORE = LiveFlags.ATTRIBUTE_PREFIX .. AssetStashRules.MORE_FLAG
local BACK_KEY = LiveFlags.ATTRIBUTE_PREFIX .. AssetStashRules.BACK_FLAG
do
	local was = ReplicatedStorage:GetAttribute(MORE)
	ReplicatedStorage:SetAttribute(MORE, false)
	ReplicatedStorage:SetAttribute(LiveFlags.READ_ATTRIBUTE, nil)
	UIShim.advance(1)
	need(SERVICES .. "DataService").onLoaded:Fire(
		game:GetService("Players").LocalPlayer,
		{ index = { Cosmo = { washed = true } }, bench = { { kind = "Latte" } } }
	)
	UIShim.advance(0.5)
	check(
		"early:index",
		assets:FindFirstChild("CleanACat_Cat_Cosmo_Dirty") == nil,
		"a save in before the switches brought its Index out"
	)
	check(
		"early:bench",
		assets:FindFirstChild("CleanACat_Cat_Latte_Dirty") ~= nil,
		"a waiting cat of a save in before the switches has no models"
	)
	ReplicatedStorage:SetAttribute(MORE, was)
	ReplicatedStorage:SetAttribute(LiveFlags.READ_ATTRIBUTE, true)
end
UIShim.advance(2)
log("services started")

local serverModels = 0
for name in partsOf do
	local group = AssetStashRules.groupOf(name)
	if group and AssetStashRules.isServerOnly(group) then
		serverModels += 1
		check(`server:{name}`, assets:FindFirstChild(name) == nil, "every client holds it")
		check(`find:{name}`, Stash.find(name) ~= nil, "the server cannot find it any more")
	end
end
check("server:some", serverModels > 20, `only {serverModels} server models found`)

-- what stands is a copy of the stashed model
local street = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
check("stands:street", street ~= nil, "PlotService placed nothing")
if street then
	local ring = SpaLayout.ring()
	local ground = street:FindFirstChild(if ring then SpaLayout.RING_NAME else "Street")
	check("stands:ground", ground ~= nil and countParts(ground) > 300, "no town or street stands")
	for slot = 1, SpaLayout.PLOT_COUNT do
		local plot = SpaLayout.plotModel(slot)
		local n = if plot then countParts(plot) else 0
		check(`stands:plot{slot}`, n > 200, `{n} parts stand`)
	end
	if Workspace:GetAttribute(SpaLayout.WINTER_ON_ATTRIBUTE) == true then
		check("stands:winter", street:FindFirstChild(SpaLayout.WINTER_NAME) ~= nil, "no snow lies")
	end
end

-- (issue 4393) the town square's stands, each a whole copy, and their snow
local TownPropRules = need("ReplicatedStorage.Shared.TownPropRules")
local WinterLayerRules = need("ReplicatedStorage.Shared.WinterLayerRules")
if street and SpaLayout.ring() then
	local town = street:FindFirstChild(SpaLayout.RING_NAME)
	local stations = if town then town:FindFirstChild(TownPropRules.FOLDER) else nil
	-- the snow, whatever the shim's date says: the attribute is what TownMapService follows
	local wasWinter = Workspace:GetAttribute(SpaLayout.WINTER_ON_ATTRIBUTE)
	Workspace:SetAttribute(SpaLayout.WINTER_ON_ATTRIBUTE, true)
	UIShim.advance(0.5)
	local snow = if town then town:FindFirstChild(WinterLayerRules.STALL_FOLDER) else nil
	local stood, layers = 0, 0
	for _, prop in TownPropRules.wanted(true, LiveFlags.isOn) do
		local name = TownPropRules.NAME_PREFIX .. prop.station
		local asset = TownPropRules.assetOf(prop, LiveFlags.isOn)
		local model = if stations then stations:FindFirstChild(name) else nil
		stood += 1
		check(
			`prop:{asset}`,
			model ~= nil
				and model:GetAttribute(TownPropRules.ASSET_ATTRIBUTE) == asset
				and countParts(model) >= partsOf[asset],
			`{name} does not stand, or not whole`
		)
		local layer = asset .. WinterLayerRules.SUFFIX
		if partsOf[layer] then
			layers += 1
			local placed = if snow
				then snow:FindFirstChild(name .. WinterLayerRules.SUFFIX)
				else nil
			check(
				`prop:{layer}`,
				placed ~= nil and countParts(placed) == partsOf[layer],
				"the snow does not lie on it"
			)
		end
	end
	Workspace:SetAttribute(SpaLayout.WINTER_ON_ATTRIBUTE, wasWinter)
	UIShim.advance(0.5)
	-- (bellsGone, issue 4744) six since the Event Booth is out; its own checks are in BellSwapRules.spec
	check("prop:some", stood >= 6 and layers >= 4, `only {stood} stands and {layers} layers wanted`)
	out(`NOTE {stood} town stands stand, {layers} with snow`)
end

local function complete(kind: string): boolean
	for _, name in kindModels[kind] or {} do
		if assets:FindFirstChild(name) == nil then
			return false
		end
	end
	return kindModels[kind] ~= nil
end
local function isOut(kind: string): boolean
	return assets:FindFirstChild(`CleanACat_Cat_{kind}_Dirty`) ~= nil
end

local kinds = table.clone(AssetStashRules.CAT_KINDS)
for _, kind in AssetStashRules.MORE_KINDS do
	table.insert(kinds, kind)
end
for _, kind in kinds do
	check(`kind:{kind}`, kindModels[kind] ~= nil, "no model of that name in the place file")
end
check("need:start", not isOut("Biscuit"), "a cat nobody has is in Assets")
Stash.need("CleanACat_Cat_Biscuit_Dirty_Loaf")
check("need:name", complete("Biscuit"), "not every model came back")
Stash.need("Moonstag")
check("need:kind", complete("Moonstag"), "not every model came back")

-- six players' customers, hour after hour
local tier = 5
local lineOf: { { string } } = {}
local rolledAt: { [string]: number } = {}
Stash.inPlay(function()
	return lineOf
end)
local rng = Random.new(11)
local function roll(): string
	return CatRules.roll(function()
		return rng:NextNumber()
	end, false, tier)
end
for index = 1, PLAYERS do
	lineOf[index] = {}
end
local clock = 0
local missing = 0
local missingSaid = ""
local BACK = AssetStashRules.BACK_AFTER
for hour = 1, HOURS do
	local most, sum, looks = 0, 0, 0
	for _ = 1, 3600 / STEP do
		clock += STEP
		for index, line in lineOf do
			if (clock + index * 7) % WASH_SECONDS < STEP then
				if #line >= LINE then
					local gone = table.remove(line, 1)
					rolledAt[gone] = clock
				end
				table.insert(line, roll())
			end
			for _, kind in line do
				rolledAt[kind] = clock
				if kindModels[kind] and not complete(kind) then
					missing += 1
					missingSaid = kind
				end
			end
		end
		UIShim.advance(STEP)
		local _, now = heldParts()
		most = math.max(most, now)
		sum += now
		looks += 1
	end
	local recent = 0
	for kind, at in rolledAt do
		if clock - at <= BACK and AssetStashRules.isCatKind(kind) then
			recent += 1
		end
	end
	local parts, now = heldParts()
	out(
		`NOTE after {hour} h: {now} of {#kinds} cats out ({recent} in the last {BACK / 60} min, most {most}, mean {math.floor(
			sum / looks + 0.5
		)}), {parts} parts on every client`
	)
	check(`old:{hour}`, now <= recent + KEEP, `{now} cats are out, {recent} were had lately`)
	log(`hour {hour}`)
end
check("missing", missing == 0, `{missing} times a cat in play had no models, last {missingSaid}`)

-- everyone leaves: the cats go back, the first cats and what clients clone stay
table.clear(lineOf)
UIShim.advance(BACK + 60 * 40)
local parts, left = heldParts()
check("old:empty", left == 0, `{left} cats still out with nobody in the server`)
out(`NOTE with nobody left {parts} parts`)

-- stashMore turned off and on while a player has a special cat: off brings it out with no one asking for it by name
do
	local more, back =
		ReplicatedStorage:GetAttribute(MORE), ReplicatedStorage:GetAttribute(BACK_KEY)
	ReplicatedStorage:SetAttribute(BACK_KEY, false)
	ReplicatedStorage:SetAttribute(MORE, false)
	UIShim.advance(12)
	check("flip:off", complete("Moonstag"), "stashMore off did not bring the special cats back")
	lineOf[1] = { "Moonstag" }
	ReplicatedStorage:SetAttribute(MORE, true)
	UIShim.advance(12)
	check("flip:held", complete("Moonstag"), "a cat in play lost its models when stashMore came on")
	check("flip:on", not isOut("Djinn"), "a cat nobody has stayed out when stashMore came on")
	table.clear(lineOf)
	ReplicatedStorage:SetAttribute(MORE, more)
	ReplicatedStorage:SetAttribute(BACK_KEY, back)
	UIShim.advance(12)
end

-- a save that has washed everything
local found: { [string]: boolean } = {}
local index = {}
for _, kind in kinds do
	index[kind] = { washed = true }
end
AssetStashRules.kindsIn(
	{ index = index, indexMarks = { Cosmo = true }, bench = { { kind = "Latte" } } },
	LiveFlags.isOn(AssetStashRules.MORE_FLAG),
	found
)
local n = 0
for _ in found do
	n += 1
end
check("server:index", n == 1 and found.Latte == true, `a full Cat Index brings {n} cats out`)
check(
	"vip",
	Stash.find("CleanACat_Cat_Moonstag_Sit_Lite") ~= nil
		or Stash.find("CleanACat_Cat_Moonstag_Sit") ~= nil,
	"the VIP Room cannot find a special cat"
)
return OUT
