--!strict
-- BellSwapRules: what a save's leftover Winter Bells things become once the event is taken out (switch bellsGone,
-- ChristmasRules.gone; issue 4744; design features/cosmetic-crate.md, "What players hold when the event goes").
-- Once a save (bellsSwapped):
--   bells             a Cosmetic Crate for each full BELLS_CRATE, the rest at ChristmasRules.COINS_PER_BELL
--   waiting presents  their bells (ChristmasRules.presentsBells), then as bells
--   free globe rolls  a crate each
--   shards            a crate for each SHARDS_CRATE, a part counting as a full one
--   over CRATES_MAX   CRATE_COINS for each crate over
-- Shards that came with Robux rolls pay SHARD_COINS each and never a crate: nothing random comes from Robux.
-- A save the event's own last day already paid in coins (bellsEnded, BellService) swaps only its shards. What an older
-- server adds after the swap pays coins, at the same worth. Looks, pets and Snow Crates are not touched.
-- Pure, so tests/specs/BellSwapRules.spec.luau covers it; BellService runs it and gives what it returns.
local ChristmasRules = require(script.Parent:WaitForChild("ChristmasRules"))
local EventGachaRules = require(script.Parent:WaitForChild("EventGachaRules"))

local BellSwapRules = {}

BellSwapRules.BELLS_CRATE = EventGachaRules.BELLS[1] -- one globe roll's price
BellSwapRules.SHARDS_CRATE = 25
BellSwapRules.CRATES_MAX = 40
BellSwapRules.CRATE_COINS = 1000
BellSwapRules.SHARD_COINS = 40

export type Swap = { crates: number, coins: number }

local function whole(raw: unknown): number
	return if type(raw) == "number"
			and raw == raw
			and raw < math.huge
		then math.max(0, math.floor(raw))
		else 0
end

-- Empties `save` of its bells, presents, rolls and shards, marks it swapped and returns what to give for them.
-- `isOn` (a test) reads the switches; LiveFlags in ChristmasRules otherwise.
function BellSwapRules.take(save: { [string]: any }, isOn: ((string) -> boolean)?): Swap
	local gacha = EventGachaRules.clean(save.bellsGacha)
	local presentBells, presents = ChristmasRules.presentsBells(
		save.bellsDay,
		ChristmasRules.cleanOwned(save.bellsItems),
		isOn
	)
	local bells = whole(save.bells) + presentBells
	local rolls, paid = gacha.free, gacha.paid
	local shards = gacha.shards - paid
	local crates, coins = 0, paid * BellSwapRules.SHARD_COINS

	if save.bellsSwapped == true then
		coins += shards * BellSwapRules.SHARD_COINS
	else
		crates += math.ceil(shards / BellSwapRules.SHARDS_CRATE)
	end
	if save.bellsSwapped == true or save.bellsEnded == true then
		coins += bells * ChristmasRules.COINS_PER_BELL + rolls * BellSwapRules.CRATE_COINS
	else
		crates += bells // BellSwapRules.BELLS_CRATE + rolls
		coins += bells % BellSwapRules.BELLS_CRATE * ChristmasRules.COINS_PER_BELL
	end
	local over = math.max(0, crates - BellSwapRules.CRATES_MAX)
	crates -= over
	coins += over * BellSwapRules.CRATE_COINS

	if save.bells ~= nil then
		save.bells = 0
	end
	if type(save.bellsGacha) == "table" then
		-- the rolls and the luck count stay: the Cosmetic Crate starts from that count
		gacha.free, gacha.shards, gacha.paid = 0, 0, 0
		save.bellsGacha = gacha
	end
	if presents > 0 then
		save.bellsDay.presents = whole(save.bellsDay.presents) + presents
	end
	save.bellsEnded = true
	save.bellsSwapped = true
	return { crates = crates, coins = coins }
end

-- The one pop up that shows what came (ToastRules.popOf: a title and a line under it), nil when nothing did.
function BellSwapRules.text(swap: Swap): string?
	local parts: { string } = {}
	if swap.crates > 0 then
		table.insert(parts, `{swap.crates} Cosmetic Crate{if swap.crates == 1 then "" else "s"}`)
	end
	if swap.coins > 0 then
		table.insert(parts, `{swap.coins} coins`)
	end
	if #parts == 0 then
		return nil
	end
	local verb = if swap.crates == 1 and swap.coins == 0 then "is" else "are"
	return `{table.concat(parts, " and ")} {verb} yours! The winter event is over`
end

return table.freeze(BellSwapRules)
