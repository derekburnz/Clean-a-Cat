--!strict
-- ShopVisits (switch shopTrack, issue 4610): each player's Shop visit, from what their client reports to the events of
-- ShopTrackRules. Every word is checked against a fixed list; a lie only moves our own chart. ShopTrackService makes
-- the one the game uses; tests/specs/ShopVisits.spec.luau makes its own with a caught `send`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local ShopPageRules = require(Shared:WaitForChild("ShopPageRules"))
local ShopTrackRules = require(Shared:WaitForChild("ShopTrackRules"))
local StoreTabRules = require(Shared:WaitForChild("StoreTabRules"))

local ShopVisits = {}

export type ShopVisits<K> = {
	report: (who: K, rawWhat: unknown, rawKey: unknown, rawHow: unknown) -> (),
	leave: (who: K) -> (), -- the player left: a visit still open is sent
}

function ShopVisits.new<K>(
	send: (who: K, name: string, value: number, fields: { string }) -> (),
	isOn: (flag: string) -> boolean
): ShopVisits<K>
	local visits: { [K]: ShopTrackRules.Visit } = {}
	local counts: { [K]: number } = {} -- visits this session, up to VISITS_MAX

	local function finish(who: K)
		local visit = visits[who]
		visits[who] = nil
		if visit == nil or not isOn(ShopTrackRules.FLAG) then
			return
		end
		ShopTrackRules.hide(visit, os.clock())
		local shown: { string } = {}
		-- (passTabRests) between seasons the player had no CatPass tab to open, so "All tabs" does not wait for it
		local catPass = StoreTabRules.passShown(isOn, CatPassRules.now())
		if ShopPageRules.on(isOn) then
			shown = ShopPageRules.always(isOn, catPass)
		else
			for _, tab in StoreTabRules.tabs(isOn, catPass) do
				table.insert(shown, tab.id)
			end
		end
		send(
			who,
			ShopTrackRules.VISIT,
			math.floor(visit.seconds + 0.5),
			ShopTrackRules.fields(visit, shown)
		)
	end

	local function onTab(who: K, tab: string)
		local visit = visits[who]
		local opened = visit == nil
		if visit == nil then
			local count = (counts[who] or 0) + 1
			if count > ShopTrackRules.VISITS_MAX then
				return
			end
			counts[who] = count
			visit = ShopTrackRules.start(tab, os.clock())
			visits[who] = visit
		end
		if ShopTrackRules.see(visit, tab, os.clock()) then
			send(who, ShopTrackRules.TAB, 1, { tab, if opened then "opened_on" else "went_to" })
		end
	end

	local function report(who: K, rawWhat: unknown, rawKey: unknown, rawHow: unknown)
		local what = Guard.oneOf(rawWhat, ShopTrackRules.WHATS)
		if what == nil or not isOn(ShopTrackRules.FLAG) then
			return
		end
		if what == "tab" then
			local tab = Guard.oneOf(rawKey, ShopTrackRules.TABS)
			if tab then
				onTab(who, tab)
			end
			return
		end
		local visit = visits[who]
		if visit == nil then
			return
		end
		if what == "hidden" then
			ShopTrackRules.hide(visit, os.clock())
		elseif what == "done" then
			finish(who)
		elseif what == "tap" then
			local item = Guard.oneOf(rawKey, ShopTrackRules.ITEMS)
			local how = Guard.oneOf(rawHow, ShopTrackRules.HOWS)
			local tap = if item and how then ShopTrackRules.tap(visit, item, how) else nil
			if tap then
				send(who, ShopTrackRules.TAP, 1, { tap.item, tap.tab, tap.how })
			end
		end
	end

	return {
		report = report,
		leave = function(who: K)
			finish(who)
			counts[who] = nil
		end,
	}
end

return ShopVisits
