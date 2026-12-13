--!strict
-- SaveKeep: keeping what this server does not know (issue 1469, switch saveKeep).
--
-- A publish reaches new servers only, so older and newer servers run side by side and a player can move between
-- them. A newer server can write a value this server's code has never heard of: a cat added in an update, a new
-- build item. The services tidy the save before they trust it, and a tidy that keeps only what THIS server knows
-- erases the newer server's work the moment it is written back (issue 1447's walk-through found four such places).
--
-- The rule here: tidy the VIEW, never the save. An entry that is well formed but names something this server does
-- not know is a "stranger". It stays in the save, untouched, and is left out of everything the game reads, draws,
-- pays or sends. A broken entry (not a table, no name) is still dropped.
--
-- Two ways to keep one, both pure (tests/specs/SaveKeep.spec.luau):
-- - In place, where the game only ever reads what it knows: the Cat Index and Finish now credits (strangersOf) and
--   the window's residents (strangersIn). The service writes its checked entries back and puts the strangers back
--   beside them.
-- - Parked, where the game works on the save's own table: running builds and hotel stays. A stranger there would be
--   finished or paid by code that cannot name it, so park() moves it to a side list (save.keptBuilds,
--   save.hotel.kept) and restore() puts it back on a server that knows it, once its place is free.

local SaveKeep = {}

SaveKeep.FLAG = "saveKeep"

-- (issue 2963) The same rule for what a player paid for or won: looks packs (save.packs), Winter Bells items and their
-- sources (save.bellsItems, save.bellsSource) and supplies (save.supplies). Before it, a server wrote these back with
-- only the ids it knew, so a pack or item from a newer publish was erased by the next grant on an older server, and
-- the stored Robux receipt meant it never came back. Read by LooksPackService, BellService and SupplyService.
SaveKeep.PAID_FLAG = "keepPaidItems"

-- The most entries one parked list holds. Only this game's own servers write a save, so the list stays at a
-- handful; the cap is a floor under a mistake, so that a parked list can never grow a save without end.
SaveKeep.MAX_PARKED = 40

export type Parked = { key: string, value: unknown }

-- The entries of the map `raw` that are strangers: a text key whose value `isStranger` says is well formed but not
-- known to this server. The values are the save's own, not copies.
function SaveKeep.strangersOf(
	raw: unknown,
	isStranger: (key: string, value: unknown) -> boolean
): { [string]: unknown }
	local out: { [string]: unknown } = {}
	if type(raw) ~= "table" then
		return out
	end
	for key, value in raw :: { [unknown]: unknown } do
		if type(key) == "string" and value ~= nil and isStranger(key, value) then
			out[key] = value
		end
	end
	return out
end

-- Puts the strangers of the map `raw` back into `checked`, the same entries as this server reads them. A key that
-- `checked` already holds is left alone. Returns `checked`.
function SaveKeep.putBack<T>(
	checked: { [string]: T },
	raw: unknown,
	isStranger: (key: string, value: unknown) -> boolean
): { [string]: T }
	local into = checked :: { [string]: any }
	for key, value in SaveKeep.strangersOf(raw, isStranger) do
		if into[key] == nil then
			into[key] = value
		end
	end
	return checked
end

-- The entries of the list `raw` that are strangers, in order.
function SaveKeep.strangersIn(raw: unknown, isStranger: (value: unknown) -> boolean): { unknown }
	local out: { unknown } = {}
	if type(raw) ~= "table" then
		return out
	end
	for _, value in raw :: { unknown } do
		if value ~= nil and isStranger(value) then
			table.insert(out, value)
		end
	end
	return out
end

-- The well formed entries of a parked list (anything else in it is dropped).
local function parkedOf(kept: unknown): { Parked }
	local out: { Parked } = {}
	if type(kept) ~= "table" then
		return out
	end
	for _, entry in kept :: { unknown } do
		if type(entry) == "table" then
			local e = entry :: { [string]: unknown }
			if type(e.key) == "string" and e.value ~= nil then
				table.insert(out, { key = e.key :: string, value = e.value })
			end
		end
	end
	return out
end

-- Parks the strangers of the map `raw`: returns the parked list `kept` with them added at the end, or nil when
-- there is nothing parked (so an untouched save gains no field). `raw` itself is not changed; the caller writes its
-- own checked map over it. The very same value is never parked twice, and a list at MAX_PARKED takes no more.
function SaveKeep.park(
	raw: unknown,
	kept: unknown,
	isStranger: (key: string, value: unknown) -> boolean
): { Parked }?
	local out = parkedOf(kept)
	for key, value in SaveKeep.strangersOf(raw, isStranger) do
		local already = false
		for _, entry in out do
			if entry.key == key and entry.value == value then
				already = true
				break
			end
		end
		if not already and #out < SaveKeep.MAX_PARKED then
			table.insert(out, { key = key, value = value })
		end
	end
	return if #out > 0 then out else nil
end

-- Puts parked entries back: each one that `checked` now accepts (it returns the entry as this server reads it, or
-- nil for one it still does not know), and whose key is free in `into`, moves into `into`, oldest first. Returns
-- the parked list that is left, or nil when it is empty.
function SaveKeep.restore<T>(
	kept: unknown,
	into: { [string]: T },
	checked: (key: string, value: unknown) -> T?
): { Parked }?
	local left: { Parked } = {}
	for _, entry in parkedOf(kept) do
		local now = if into[entry.key] == nil then checked(entry.key, entry.value) else nil
		if now ~= nil then
			into[entry.key] = now
		else
			table.insert(left, entry)
		end
	end
	return if #left > 0 then left else nil
end

-- Puts the strangers of the list `raw` at the end of `checked`, in their order. Returns `checked`.
function SaveKeep.addBack<T>(
	checked: { T },
	raw: unknown,
	isStranger: (value: unknown) -> boolean
): { T }
	local into = checked :: { any }
	for _, value in SaveKeep.strangersIn(raw, isStranger) do
		table.insert(into, value)
	end
	return checked
end

-- (issue 2963) `checked` (the ids this server knows, cleaned) with the text ids of the list `raw` that `isKnown` does
-- not know put back at the end, in their order and once each: a new list, `checked` itself is not changed. Anything
-- else in `raw` (not text, empty, a known id) is left to `checked`. At most MAX_PARKED strangers are kept.
function SaveKeep.keepIds(
	checked: { string },
	raw: unknown,
	isKnown: (id: string) -> boolean
): { string }
	local function isStranger(value: unknown): boolean
		if type(value) ~= "string" then
			return false
		end
		local id = value :: string
		return id ~= "" and not isKnown(id)
	end
	local out = table.clone(checked)
	local kept = 0
	for _, value in SaveKeep.strangersIn(raw, isStranger) do
		local id = value :: string
		if kept < SaveKeep.MAX_PARKED and table.find(out, id) == nil then
			table.insert(out, id)
			kept += 1
		end
	end
	return out
end

return table.freeze(SaveKeep)
