--!strict
-- DecorCrateRules: Decor Crates the player holds and opens with their own tap (switch decorCrates, issue 3582).
-- Derek 2026-12-19: "make decor crates something you can get and open so its easier to get decor". A Decor Crate
-- builds one decor piece at once from TownStallRules.DECOR_CRATE_POOL, picked on the server from the pieces the player
-- has not built yet, each the same chance; the Crates window's Decor Crate card lists those pieces with their chance
-- before any open. A crate opened with every piece already built pays REFUND coins instead, and the card says so.
-- Held count: the save's `decorCrates` (0 to MAX), shown to the client as the Player attribute ATTRIBUTE. Got from the
-- Travelling Stall's Decor Crate row (stallStock) while this switch is on; other rewards may give them later.
-- (decorRoll, issue 4508; Derek 2026-12-25: "no animation for decor crate opening (like the rest of crates)") With
-- that switch the server answers an open with OPENED(piece, pool), and the client plays the crates' own roll
-- (UI/PetRoll) over the pieces the crate could give, then one prize pop up.
-- (decorAny, issue 4522) With that switch a crate gives any piece not built yet, whatever the build order or the spa's
-- level; without it only the next one the Build window offers, so a new spa's crate paid coins with no decor built.
-- (decorRow, issue 4523) With that switch the Pets window's crates row counts held Decor Crates too.
-- Pure, so tests/specs/DecorCrateRules.spec.luau covers it; DecorCrateService holds the remote.
local RollRules = require(script.Parent:WaitForChild("RollRules"))
local TownStallRules = require(script.Parent:WaitForChild("TownStallRules"))

local DecorCrateRules = {}

DecorCrateRules.FLAG = "decorCrates"
DecorCrateRules.KIND = "decor" -- its card's kind in the Crates window (not a pet crate kind)
DecorCrateRules.ATTRIBUTE = "DecorCrates" -- Player attribute: Decor Crates held
DecorCrateRules.POOL_ATTRIBUTE = "DecorCratePool" -- Player attribute: the pieces still to get, ids joined by ","
DecorCrateRules.REMOTE = "OpenDecorCrate" -- () client -> server
DecorCrateRules.ROLL_FLAG = "decorRoll"
DecorCrateRules.ANY_FLAG = "decorAny"
DecorCrateRules.ROW_FLAG = "decorRow"
DecorCrateRules.OPENED = "DecorCrateOpened" -- (piece, pool) server -> client
DecorCrateRules.COINS = "coins" -- OPENED's piece when every decor was built and the crate paid REFUND
DecorCrateRules.ROLL_TIER = 3 -- every landing the same (CrateFlowRules.burstAt): each piece has the same chance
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

-- (decorRow) What the Pets window's crates row counts: the pet crates held (`kind` and `count`) and `decor` Decor
-- Crates. A pet crate keeps its own picture; KIND only when Decor Crates are all there is.
function DecorCrateRules.withRow(kind: string?, count: number, decor: number): (string?, number)
	if decor <= 0 then
		return kind, count
	end
	return kind or DecorCrateRules.KIND, count + decor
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

-- (decorRoll) Whether `raw` is something an open can give: a known piece, or COINS.
function DecorCrateRules.isPrize(raw: unknown): boolean
	return raw == DecorCrateRules.COINS
		or (type(raw) == "string" and table.find(TownStallRules.DECOR_CRATE_POOL, raw) ~= nil)
end

-- (decorRoll) A prize's name and picture.
function DecorCrateRules.face(prize: string): { name: string, icon: string }
	if prize == DecorCrateRules.COINS then
		return { name = `{DecorCrateRules.REFUND} coins`, icon = "Coins" }
	end
	return {
		name = TownStallRules.nameOf({
			slot = "s2",
			id = prize,
			price = 0,
			kind = TownStallRules.DECOR,
		}),
		icon = `ShopBuild{prize}`,
	}
end

-- (decorRoll) The strip that lands on `won` (RollRules.CARDS long, `won` at RollRules.LAND): the other cards come from
-- `pool`, the pieces this crate could give, each as likely as the next, never the same twice in a row while there is
-- another. `random()` gives 0 to 1.
function DecorCrateRules.strip(pool: { string }, won: string, random: () -> number): { string }
	local out: { string } = table.create(RollRules.CARDS, won)
	for index = 1, RollRules.CARDS do
		if index ~= RollRules.LAND then
			local fits: { string } = {}
			for _, id in pool do
				if id ~= out[index - 1] and not (index == RollRules.LAND - 1 and id == won) then
					table.insert(fits, id)
				end
			end
			out[index] = TownStallRules.decorPick(fits, random())
				or TownStallRules.decorPick(pool, random())
				or won
		end
	end
	return out
end

-- (decorRoll) The one pop up after the roll ("is yours" makes it the big prize pop up, ToastRules.popOf).
function DecorCrateRules.prizeText(prize: string): string
	local name = DecorCrateRules.face(prize).name
	local verb = if string.sub(name, -1) == "s" then "are" else "is"
	local where = if prize == DecorCrateRules.COINS
		then "You have every decor"
		else "In your spa now"
	return `{name} {verb} yours! {where}`
end

return table.freeze(DecorCrateRules)
