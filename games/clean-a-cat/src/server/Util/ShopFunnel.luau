--!strict
-- ShopFunnel (switch shopFunnelV2, issue 4711): the funnel shop_v2, one run for each Shop visit, from what the client
-- reports (ShopTrackRules.WHATS) and what the server says of each purchase prompt. A prompt belongs to the visit only
-- while the player is in the Shop or a window it opened; the prompt then remembers its visit, so a buy that comes after
-- the Shop closed still counts there. Reports are checked against fixed lists; a lie only moves our own chart.
-- ShopTrackService makes the one the game uses; tests/specs/ShopFunnel.spec.luau makes its own with a caught `send`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Guard = require(Shared:WaitForChild("Guard"))
local ShopTrackRules = require(Shared:WaitForChild("ShopTrackRules"))

local ShopFunnel = {}

export type Purchase = "prompt" | "cancelled" | "granted"
export type ShopFunnel<K> = {
	report: (who: K, rawWhat: unknown, rawKey: unknown, rawHow: unknown) -> (),
	-- where the prompt for `key` was asked for (a ShopTrackRules.PLACES word, or the `place` a prompt was given with:
	-- MomentOfferRules.PLACES, issue 5142); nil with the switch off
	purchase: (who: K, key: string, what: Purchase, place: string?) -> string?,
	leave: (who: K) -> (),
}

type Run = { id: string, step: number, away: boolean }

-- `send(who, session, step)` logs a step of ShopTrackRules.STEPS and says whether it went; `newId` names a visit (a
-- random GUID, never the user id).
function ShopFunnel.new<K>(
	send: (who: K, session: string, step: number) -> boolean,
	isOn: (flag: string) -> boolean,
	newId: () -> string
): ShopFunnel<K>
	local runs: { [K]: Run } = {} -- the visit that is open
	local asked: { [K]: { [string]: Run } } = {} -- by product or pass, the visit its last prompt was asked for in
	local named: { [K]: { [string]: string } } = {} -- by pass, the place its last prompt named
	local counts: { [K]: number } = {} -- visits this session, up to VISITS_MAX

	local function reach(who: K, run: Run, name: string)
		local step = table.find(ShopTrackRules.STEPS, name)
		if step and step > run.step and send(who, run.id, step) then
			run.step = step
		end
	end

	local function onTab(who: K)
		local run = runs[who]
		if run then
			run.away = false -- back in the Shop
			return
		end
		local count = (counts[who] or 0) + 1
		if count > ShopTrackRules.VISITS_MAX then
			return
		end
		counts[who] = count
		local new: Run = { id = newId(), step = 0, away = false }
		runs[who] = new
		reach(who, new, "shop_opened")
	end

	local function report(who: K, rawWhat: unknown, rawKey: unknown, rawHow: unknown)
		local what = Guard.oneOf(rawWhat, ShopTrackRules.WHATS)
		if what == nil or not isOn(ShopTrackRules.FUNNEL_FLAG) then
			return
		end
		if what == "tab" then
			if Guard.oneOf(rawKey, ShopTrackRules.TABS) then
				onTab(who)
			end
			return
		end
		local run = runs[who]
		if run == nil then
			return
		end
		if what == "away" then
			run.away = true
		elseif what == "done" then
			runs[who] = nil
		elseif
			what == "tap"
			and Guard.oneOf(rawKey, ShopTrackRules.ITEMS)
			and Guard.oneOf(rawHow, ShopTrackRules.HOWS)
		then
			reach(who, run, "item_tapped")
		end
	end

	local function purchase(who: K, key: string, what: Purchase, place: string?): string?
		if not isOn(ShopTrackRules.FUNNEL_FLAG) then
			return nil
		end
		local places = named[who] or {}
		named[who] = places
		local at = if what == "prompt" then place else places[key]
		places[key] = (if what == "prompt" then place else nil) :: any
		local run: Run? = nil
		if what == "prompt" then
			local open = runs[who]
			run = if open and not open.away and at == nil then open else nil -- a named place is no Shop visit
			local mine = asked[who] or {}
			mine[key] = run :: any
			asked[who] = mine
			if run then
				reach(who, run, "prompt_shown")
			end
		else
			local mine = asked[who]
			if mine then
				run = mine[key]
				mine[key] = nil
			end
			if run and what == "granted" then
				reach(who, run, "bought")
			end
		end
		return at or if run then ShopTrackRules.PLACES.shop else ShopTrackRules.PLACES.other
	end

	return {
		report = report,
		purchase = purchase,
		leave = function(who: K)
			runs[who] = nil
			asked[who] = nil
			named[who] = nil
			counts[who] = nil
		end,
	}
end

return ShopFunnel
