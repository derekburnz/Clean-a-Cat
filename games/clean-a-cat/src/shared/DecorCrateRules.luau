--!strict
-- DecorCrateRules: Decor Crates the player holds and opens with their own tap (switch decorCrates, issue 3582).
-- Derek 2026-12-19: "make decor crates something you can get and open so its easier to get decor". A Decor Crate
-- builds one decor piece at once from TownStallRules.DECOR_CRATE_POOL, picked on the server from the pieces the player
-- has not built yet, each the same chance; the Crates window's Decor Crate card lists those pieces with their chance
-- before any open. A crate opened with every piece already built pays REFUND coins instead, and the card says so.
-- Held count: the save's `decorCrates` (0 to MAX), shown to the client as the Player attribute ATTRIBUTE. Got from the
-- Travelling Stall's Decor Crate row (stallStock) while this switch is on; other rewards may give them later.
-- Pure, so tests/specs/DecorCrateRules.spec.luau covers it; DecorCrateService holds the remote.
local TownStallRules = require(script.Parent:WaitForChild("TownStallRules"))

local DecorCrateRules = {}

DecorCrateRules.FLAG = "decorCrates"
DecorCrateRules.KIND = "decor" -- its card's kind in the Crates window (not a pet crate kind)
DecorCrateRules.ATTRIBUTE = "DecorCrates" -- Player attribute: Decor Crates held
DecorCrateRules.POOL_ATTRIBUTE = "DecorCratePool" -- Player attribute: the pieces still to get, ids joined by ","
DecorCrateRules.REMOTE = "OpenDecorCrate" -- () client -> server
DecorCrateRules.MAX = 99 -- the most one save holds
DecorCrateRules.REFUND = 1250 -- coins for a crate opened with every piece already built
DecorCrateRules.NAME = TownStallRules.DECOR_CRATE_NAME
DecorCrateRules.ICON = TownStallRules.DECOR_CRATE_ICON
DecorCrateRules.COLOURS =
	table.freeze({ top = Color3.fromHex("FFD9A8"), bottom = Color3.fromHex("E9A35B") }) -- warm wood

-- The save's count read safely: a whole number from 0 to MAX.
function DecorCrateRules.clean(raw: unknown): number
	if type(raw) ~= "number" or raw ~= raw then
		return 0
	end
	return math.clamp(math.floor(raw), 0, DecorCrateRules.MAX)
end

-- Each piece's chance as words ("25%") for a pool of `n`, or "" with none.
function DecorCrateRules.chanceText(n: number): string
	if n <= 0 then
		return ""
	end
	return `{math.floor(100 / n + 0.5)}%`
end

-- (issue 3708) One outcome on the Travelling Stall's Decor Crate card: a picture over its chance.
export type Odd = { icon: string, text: string, say: string }

-- The Decor Crate's outcomes for the stall card, so its odds always show before a buy (rule 9): each piece the player
-- can still get (`pool`) at the same chance; with none left and the crate held (`held`, this switch) the REFUND coins
-- at 100%, which is what an open then pays. Empty only when the crate can not be bought (no pool, not held).
function DecorCrateRules.stallOdds(pool: { string }, held: boolean?): { Odd }
	local out: { Odd } = {}
	local chance = DecorCrateRules.chanceText(#pool)
	for _, id in pool do
		table.insert(out, { icon = `ShopBuild{id}`, text = chance, say = `{id} {chance}` })
	end
	if #out == 0 and held then
		table.insert(
			out,
			{ icon = "Coins", text = "100%", say = `{DecorCrateRules.REFUND} coins 100%` }
		)
	end
	return out
end

export type Piece = { id: string, icon: string, open: boolean }

-- The POOL_ATTRIBUTE's ids: known pieces only, at most the pool's length.
function DecorCrateRules.readPool(raw: unknown): { string }
	local out: { string } = {}
	if type(raw) ~= "string" then
		return out
	end
	for id in string.gmatch(raw, "[^,]+") do
		if
			table.find(TownStallRules.DECOR_CRATE_POOL, id) ~= nil
			and table.find(out, id) == nil
		then
			table.insert(out, id)
		end
	end
	return out
end

-- The card's pieces: every piece in the game now (`shown`), each marked open while the player can still get it.
function DecorCrateRules.pieces(shown: { string }, canGet: (string) -> boolean): { Piece }
	local out: { Piece } = {}
	for _, id in shown do
		table.insert(out, { id = id, icon = `ShopBuild{id}`, open = canGet(id) })
	end
	return out
end

return table.freeze(DecorCrateRules)
