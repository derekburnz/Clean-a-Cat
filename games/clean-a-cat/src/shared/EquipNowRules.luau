--!strict
-- EquipNowRules: the "Equip now" button on a prize pop up (issue 4186, switch equipNow). Derek, 2026-12-23: "when
-- getting decor/cosmetics for first time give an equip now button that equips it and closes the pop up". Pure, so
-- tests/specs/EquipNowRules.spec.luau covers it; UI/EquipNow holds the new looks and draws the button.
--
-- A look is new when the server's wear state (PassWearRules.State) lists it as owned and the state before did not: a
-- cat outfit or accessory, or a spa look (walls, counter, lights, roof, holiday). A duplicate never changes what is
-- owned, so only a first get counts. A new look whose slot was empty goes on by itself (PassWearRules.putOn), and a
-- look that is on is never offered: the button is for the look that would otherwise wait in Looks or Spa decor.
-- Decor that is built (a Decor Crate's piece, a build) stands in the spa at once, so it has nothing to equip.
--
--   EquipNowRules.fresh(before, after, now)   the looks `after` owns that `before` did not, not on in `after`
--   EquipNowRules.keep(looks, state, now, window)   those still owned, still off and young enough
--   EquipNowRules.offer(looks, state, now, window)  what one tap puts on: one per slot, the newest, oldest first
--   EquipNowRules.among(looks, ids)           only the looks whose id is in `ids` (one roll's own prizes)
--   EquipNowRules.without(looks, gone)        `looks` with every look of `gone` taken out
--   EquipNowRules.icon(looks)                 the button's picture: the newest look itself
local CosmeticsViewRules = require(script.Parent:WaitForChild("CosmeticsViewRules"))
local PassWearRules = require(script.Parent:WaitForChild("PassWearRules"))
local RoofLookRules = require(script.Parent:WaitForChild("RoofLookRules"))

local EquipNowRules = {}

EquipNowRules.FLAG = "equipNow"
EquipNowRules.WORDS = "Equip now"
EquipNowRules.WINDOW = 6 -- seconds a new look waits for its prize pop up
EquipNowRules.ROLL_WINDOW = 180 -- a Snow Globe roll's whole reveal (ten items, each looked at)
EquipNowRules.LATE = 2 -- a pop up this young still takes a look that lands after it (a pack's looks come a frame late)
EquipNowRules.MOST = 4 -- the wear asks one tap sends: the wear remote's burst (PassWearService)
EquipNowRules.BULK = 12 -- more new looks than this at once is a switch turning on, not a prize

export type Look = { kind: string, id: string, at: number }

local function owns(state: PassWearRules.State?, kind: string, id: string): boolean
	if state == nil then
		return false
	end
	local list = state.owned[kind]
	return list ~= nil and table.find(list, id) ~= nil
end

-- The looks `after` owns that `before` did not and that are not on, each stamped `now`. Empty with no `before` (the
-- join's first state lists everything) and when more than BULK came at once.
function EquipNowRules.fresh(
	before: PassWearRules.State?,
	after: PassWearRules.State?,
	now: number
): { Look }
	local out: { Look } = {}
	if before == nil or after == nil then
		return out
	end
	for _, kind in PassWearRules.KINDS do
		local list: { string } = after.owned[kind] or {}
		for _, id in list do
			if not owns(before, kind, id) and not PassWearRules.isOn(after, kind, id) then
				table.insert(out, { kind = kind, id = id, at = now })
			end
		end
	end
	if #out > EquipNowRules.BULK then
		return {}
	end
	return out
end

-- `looks` that `state` still owns, that are still off and no older than `window` seconds at `now`.
function EquipNowRules.keep(
	looks: { Look },
	state: PassWearRules.State?,
	now: number,
	window: number
): { Look }
	local out: { Look } = {}
	for _, look in looks do
		local age = now - look.at
		if
			age >= 0
			and age <= window
			and owns(state, look.kind, look.id)
			and not PassWearRules.isOn(state, look.kind, look.id)
		then
			table.insert(out, look)
		end
	end
	return out
end

-- What one tap on the button puts on: of the kept looks one per slot (the newest; of two that came together the later
-- in the window's order), at most MOST, oldest first so the server's rate limit meets them in the order they came.
function EquipNowRules.offer(
	looks: { Look },
	state: PassWearRules.State?,
	now: number,
	window: number
): { Look }
	local bySlot: { [string]: Look } = {}
	local order: { string } = {}
	for _, look in EquipNowRules.keep(looks, state, now, window) do
		local slot = PassWearRules.slotOf(look.kind, look.id, true)
		local held = bySlot[slot]
		if held == nil then
			table.insert(order, slot)
			bySlot[slot] = look
		elseif look.at >= held.at then
			bySlot[slot] = look
		end
	end
	local out: { Look } = {}
	for _, slot in order do
		table.insert(out, bySlot[slot])
	end
	table.sort(out, function(a: Look, b: Look): boolean
		if a.at ~= b.at then
			return a.at < b.at
		end
		return a.id < b.id
	end)
	while #out > EquipNowRules.MOST do
		table.remove(out, 1)
	end
	return out
end

-- Only the looks whose id is one of `ids`: a roll's reveal offers that roll's prizes, nothing got before it.
function EquipNowRules.among(looks: { Look }, ids: { string }): { Look }
	local out: { Look } = {}
	for _, look in looks do
		if table.find(ids, look.id) ~= nil then
			table.insert(out, look)
		end
	end
	return out
end

-- `looks` with every look of `gone` (same kind and id) taken out.
function EquipNowRules.without(looks: { Look }, gone: { Look }): { Look }
	local out: { Look } = {}
	for _, look in looks do
		local dropped = false
		for _, other in gone do
			if other.kind == look.kind and other.id == look.id then
				dropped = true
				break
			end
		end
		if not dropped then
			table.insert(out, look)
		end
	end
	return out
end

-- The button's picture in Icons: the newest offered look itself, so the button shows what goes on. nil with none. A
-- roof look offered with the spa look it came with shows that one, the prize on the pop up ("Lit tree", issue 4743).
function EquipNowRules.icon(looks: { Look }): string?
	local newest = looks[#looks]
	if newest == nil then
		return nil
	end
	local roof = RoofLookRules.get(newest.id)
	if roof ~= nil and #EquipNowRules.among(looks, { roof.base }) > 0 then
		return CosmeticsViewRules.icon(newest.kind, roof.base)
	end
	return CosmeticsViewRules.icon(newest.kind, newest.id)
end

-- What the button says to a screen reader and the UI gate: the words and the looks' names.
function EquipNowRules.says(looks: { Look }): string
	local names: { string } = {}
	for _, look in looks do
		table.insert(names, PassWearRules.NAMES[look.id] or look.id)
	end
	return `{EquipNowRules.WORDS}: {table.concat(names, ", ")}`
end

return EquipNowRules
