--!strict
-- SignDecorRules: the trims on a player's own spa name sign (the gate sign out front on the town ring), from what the
-- player owns (issue 2580; Derek, 2026-12-09: "maybe remove it from sign for now and make custometics or upgrades
-- change player sign"; spec docs/design/clean-a-cat/features/sign-decor.md). Behind the switch signDecor.
--   * Spa Sign upgrades (the Build line SpaSign1 to 3, BuildRules): any tier puts a planter of flowers in front of
--     the sign; the Neon tier adds a pink neon tube round the face, the Gold tier a gold frame instead.
--   * Winter Bells spa looks (ChristmasRules.ITEMS of kind theme) the save owns: Wreath, String lights, Snowy roof
--     and Lit tree each add their own trim (LOOKS). Owned is enough: the look need not be worn in the spa.
-- Looks only: no perk and not counted by CollectionRules, so nothing here is pay to win, and nothing is sold here.
-- The server works the list out from the save (SignDecorService) and sets the Player attribute ATTRIBUTE; every
-- client reads it and puts Model-Agent's CleanACat_Decor_Sign<id> models on that player's gate sign
-- (SignDecorController), so everyone sees everyone's sign. No save field, no remote. Pure, for the specs.

local SignDecorRules = {}

SignDecorRules.FLAG = "signDecor"
SignDecorRules.ATTRIBUTE = "SignDecor" -- Player attribute: the trim ids, comma separated, in IDS order; nil for none
SignDecorRules.ASSET_PREFIX = "CleanACat_Decor_Sign"
SignDecorRules.MODEL = "SignDecor" -- the name a placed trim gets on the client
-- Every trim, in the order they are listed and drawn: the upgrade's first, then the winter looks'.
SignDecorRules.IDS =
	table.freeze({ "Flowers", "Neon", "Gold", "Wreath", "Lights", "Icicles", "Pine" }) :: { string }
-- A Winter Bells look (ChristmasRules id) to the trim it puts on the sign.
SignDecorRules.LOOKS = table.freeze({
	Wreath = "Wreath",
	StringLights = "Lights",
	SnowyRoof = "Icicles",
	LitTree = "Pine",
}) :: { [string]: string }
-- The Spa Sign upgrade line, lowest first (BuildRules.CATALOGUE, the doorSign line).
SignDecorRules.SIGN_TIERS = table.freeze({ "SpaSign1", "SpaSign2", "SpaSign3" }) :: { string }

-- (issue 2611) A player turns each owned trim on or off from Looks > Spa looks. The trims turned off are kept in the
-- save's catPass.wear under OFF_KEY as one letter each (CODES; the wear table keeps short text only), so there is no
-- new save field. A trim is on while owned and not in that list, so a new one shows at once.
SignDecorRules.OWNED_ATTRIBUTE = "SignDecorOwned" -- Player attribute: every trim owned, on or off, in IDS order
SignDecorRules.OFF_KEY = "signOff"
SignDecorRules.REMOTE = "RequestSignDecor" -- client to server: (id: one of IDS, on: boolean)
SignDecorRules.TILE_PREFIX = "sign:" -- a Looks tile's kind: "sign:<id>", so a tap names its trim
SignDecorRules.CODES = table.freeze({
	Flowers = "F",
	Neon = "N",
	Gold = "G",
	Wreath = "W",
	Lights = "L",
	Icicles = "I",
	Pine = "P",
}) :: { [string]: string }
SignDecorRules.NAMES = table.freeze({
	Flowers = "Sign flowers",
	Neon = "Neon sign frame",
	Gold = "Gold sign frame",
	Wreath = "Sign wreath",
	Lights = "Sign lights",
	Icicles = "Sign icicles",
	Pine = "Sign pine",
}) :: { [string]: string }
-- A tile's picture (Icons): the picture of what gives the trim.
SignDecorRules.ICONS = table.freeze({
	Flowers = "ShopBuildSpaSign1",
	Neon = "ShopBuildSpaSign2",
	Gold = "ShopBuildSpaSign3",
	Wreath = "BellsWreath",
	Lights = "BellsStringLights",
	Icicles = "BellsSnowyRoof",
	Pine = "BellsLitTree",
}) :: { [string]: string }

-- The highest Spa Sign tier built in `stations` (the save's finished stations), 0 for none.
function SignDecorRules.tier(stations: unknown): number
	if type(stations) ~= "table" then
		return 0
	end
	local built = stations :: { [any]: any }
	local best = 0
	for rank, id in SignDecorRules.SIGN_TIERS do
		if built[id] == true then
			best = rank
		end
	end
	return best
end

-- The trims a save shows, in IDS order: `stations` the save's finished stations, `looks` the Winter Bells items it
-- owns (a cleaned ChristmasRules owned list; pass {} when those looks do not count now).
function SignDecorRules.decor(stations: unknown, looks: { string }): { string }
	local on: { [string]: boolean } = {}
	local tier = SignDecorRules.tier(stations)
	if tier >= 1 then
		on.Flowers = true
	end
	if tier == 2 then
		on.Neon = true
	elseif tier >= 3 then
		on.Gold = true
	end
	for _, id in looks do
		local trim = SignDecorRules.LOOKS[id]
		if trim then
			on[trim] = true
		end
	end
	local out: { string } = {}
	for _, id in SignDecorRules.IDS do
		if on[id] then
			table.insert(out, id)
		end
	end
	return out
end

-- The attribute's value for `ids`: nil for none.
function SignDecorRules.encode(ids: { string }): string?
	if #ids == 0 then
		return nil
	end
	return table.concat(ids, ",")
end

-- The trims an attribute holds (the client's side): only known ids, each once, in IDS order. Anything else is none.
function SignDecorRules.parse(raw: unknown): { string }
	local out: { string } = {}
	if type(raw) ~= "string" or #raw > 200 then
		return out
	end
	local seen: { [string]: boolean } = {}
	for _, part in string.split(raw, ",") do
		if table.find(SignDecorRules.IDS, part) then
			seen[part] = true
		end
	end
	for _, id in SignDecorRules.IDS do
		if seen[id] then
			table.insert(out, id)
		end
	end
	return out
end

-- The model's name in Assets for trim `id`, or nil for anything the game does not have.
function SignDecorRules.asset(id: string): string?
	if table.find(SignDecorRules.IDS, id) == nil then
		return nil
	end
	return SignDecorRules.ASSET_PREFIX .. id
end

-- The trims turned off, from the save's wear table (any value): known ids only.
function SignDecorRules.offOf(wear: unknown): { [string]: boolean }
	local out: { [string]: boolean } = {}
	local raw: unknown = if type(wear) == "table"
		then (wear :: { [any]: any })[SignDecorRules.OFF_KEY]
		else nil
	if type(raw) ~= "string" then
		return out
	end
	for id, code in SignDecorRules.CODES do
		if string.find(raw :: string, code, 1, true) then
			out[id] = true
		end
	end
	return out
end

-- `owned` without the trims turned off: what the sign shows.
function SignDecorRules.shown(owned: { string }, off: { [string]: boolean }): { string }
	local out: { string } = {}
	for _, id in owned do
		if not off[id] then
			table.insert(out, id)
		end
	end
	return out
end

-- Turns trim `id` on or off in `wear` (the save's catPass.wear, changed in place). False, and nothing changes, for a
-- trim not in `owned` or no change. The off list holds only owned trims' letters, in IDS order; none clears the key.
function SignDecorRules.set(
	wear: { [string]: string },
	owned: { string },
	id: string,
	on: boolean
): boolean
	if table.find(owned, id) == nil then
		return false
	end
	local off = SignDecorRules.offOf(wear)
	if (off[id] == true) == not on then
		return false
	end
	if on then
		off[id] = nil
	else
		off[id] = true
	end
	local codes = ""
	for _, each in SignDecorRules.IDS do
		if off[each] and table.find(owned, each) then
			local code: string = SignDecorRules.CODES[each]
			codes ..= code
		end
	end
	if codes == "" then
		wear[SignDecorRules.OFF_KEY] = nil
	else
		wear[SignDecorRules.OFF_KEY] = codes
	end
	return true
end

-- The Looks window's tiles for the trims: one per owned trim (`owned`), "on" while shown (`shown`), in IDS order.
-- Owned only, so none is locked; no luck chip (trims are not in the collection count). Tile is
-- CosmeticsViewRules.Tile's shape.
function SignDecorRules.tiles(owned: { string }, shown: { string }): { any }
	local out: { any } = {}
	for _, id in owned do
		local icon = SignDecorRules.ICONS[id]
		if icon then
			table.insert(out, {
				kind = SignDecorRules.TILE_PREFIX .. id,
				id = id,
				icon = icon,
				say = SignDecorRules.NAMES[id],
				state = if table.find(shown, id) then "on" else "owned",
				from = icon,
				fromText = nil,
				luck = nil,
			})
		end
	end
	return out
end

-- The trim a tile's kind names ("sign:<id>"), or nil for any other kind.
function SignDecorRules.trimOfKind(kind: string): string?
	if string.sub(kind, 1, #SignDecorRules.TILE_PREFIX) ~= SignDecorRules.TILE_PREFIX then
		return nil
	end
	local id = string.sub(kind, #SignDecorRules.TILE_PREFIX + 1)
	return if table.find(SignDecorRules.IDS, id) then id else nil
end

return table.freeze(SignDecorRules)
