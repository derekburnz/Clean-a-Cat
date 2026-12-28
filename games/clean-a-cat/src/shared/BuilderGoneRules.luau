--!strict
-- BuilderGoneRules (issue 4735, switch builderGone; Derek 2026-12-27: "remove the 2x building pass ... from the game" and
-- "make everything purchased instant"): the Second Builder pass and the Finish now buys leave the game.
--
-- It works only while buildInstant (issue 4733) is on too: with that switch off builds take time again, so the pass
-- and Finish now are worth buying and are sold as before. The order the two switches are turned on in never matters.
--
-- With it on nothing sells or shows the pass (Passes.offered and shown, AllPassesRules.sellable, PassInfoRules), the
-- Starter Pack gives the Extra Worker in its place (StarterRules.contents: the same 299 regular and 99 sale price, so
-- the pack's sum stays what it was) and no Finish now can be bought (PurchaseService.retire).
--
-- Nobody loses what they paid for. A save that holds the pass, also through Every Pass, gets one swap, once (`due`,
-- `pick`): the first of these it does not own, never random: the Extra Worker, the second pet slot, a looks pack that
-- is on sale, else COINS. Each is sold at the pass's own 99 Robux or more. The save remembers it as MARK in
-- save.passes: that record is kept by "Reset my game" with the passes themselves, so a reset never gives a second
-- swap, and an older server leaves a key it does not know alone. A Finish now receipt that Roblox still sends is paid
-- in coins (FINISH_COINS). Pure, so tests/specs/BuilderGoneRules.spec.luau covers it; BuilderGoneService runs it.

local BuilderGoneRules = {}

BuilderGoneRules.FLAG = "builderGone"
BuilderGoneRules.NEEDS = "buildInstant" -- BuildRules.ALL_NOW_FLAG
BuilderGoneRules.PASS = "SecondBuilder" -- the Passes key that leaves
BuilderGoneRules.EVERY = "AllPasses" -- AllPassesRules.KEY: Every Pass holds the pass too
BuilderGoneRules.HELPER = "Lou" -- the Passes key that takes its place: the Extra Worker
BuilderGoneRules.MARK = "BuilderSwap" -- in save.passes: this save had its swap
BuilderGoneRules.SWAPS = table.freeze({ "Lou", "SecondPetSlot" }) :: { string } -- the passes it can become, in order
-- Coins for a late Finish now by tier: what the CatPass pays for a saved one it cannot give (CatPassRules; the spec
-- keeps the two alike). The top tier is the 99 Robux one, so its coins are the last swap too.
BuilderGoneRules.FINISH_COINS = table.freeze({ 100, 300, 600, 1200, 2000 }) :: { number }
BuilderGoneRules.COINS = 2000

type IsOn = (flag: string) -> boolean
type Passes = { [string]: boolean }

-- What a swap gives: a pass or a looks pack by its key, or coins.
export type Swap = { kind: "pass" | "pack" | "coins", key: string?, coins: number? }

function BuilderGoneRules.on(isOn: IsOn?): boolean
	return isOn ~= nil and isOn(BuilderGoneRules.FLAG) and isOn(BuilderGoneRules.NEEDS)
end

-- Whether pass `key` has left the game.
function BuilderGoneRules.gone(key: string, isOn: IsOn?): boolean
	return key == BuilderGoneRules.PASS and BuilderGoneRules.on(isOn)
end

-- Whether a save with `passes` (save.passes) is still owed its swap.
function BuilderGoneRules.due(passes: Passes, isOn: IsOn?): boolean
	return BuilderGoneRules.on(isOn)
		and passes[BuilderGoneRules.MARK] ~= true
		and (passes[BuilderGoneRules.PASS] == true or passes[BuilderGoneRules.EVERY] == true)
end

-- Every Pass bought here after the pass left was sold without it, so it is owed no swap: called just before that
-- buy is written into `passes`. One found on a join is not known to be a later buy, so it does get its swap.
function BuilderGoneRules.boughtNow(passes: Passes, key: string, isOn: IsOn?)
	if
		key == BuilderGoneRules.EVERY
		and BuilderGoneRules.on(isOn)
		and passes[BuilderGoneRules.PASS] ~= true
	then
		passes[BuilderGoneRules.MARK] = true
	end
end

-- The swap for a player: `owns(key)` is whether they hold that pass, `packs` the looks packs they could buy now.
function BuilderGoneRules.pick(owns: (key: string) -> boolean, packs: { string }): Swap
	for _, key in BuilderGoneRules.SWAPS do
		if not owns(key) then
			return { kind = "pass", key = key }
		end
	end
	if packs[1] then
		return { kind = "pack", key = packs[1] }
	end
	return { kind = "coins", coins = BuilderGoneRules.COINS }
end

-- The one line the player reads about their swap; `name` is what they got ("an Extra Worker").
function BuilderGoneRules.swapText(name: string): string
	return `Builds are instant now, so your second builder is now {name}. Thank you!`
end

function BuilderGoneRules.finishText(coins: number): string
	return `Builds are instant now, so your Finish now became {coins} coins. Thank you!`
end

return table.freeze(BuilderGoneRules)
