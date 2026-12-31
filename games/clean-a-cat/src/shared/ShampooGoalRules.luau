--!strict
-- ShampooGoalRules: the goal "Use Bubble Shampoo on a cat" (switch shampooGoal, issue 4167; Derek 2026-12-23: "make
-- one of the early goals (maybe replace brush upgrade ...) make it instead buying like the bubble shampoo then using
-- it so they know that part of the game"). GuideRules puts it in the place of "Upgrade the Brush" (PATH's "Wash 5
-- cats" with toolLevels off), swapped in place so no saved place moves. One goal, three taps the arrow leads through:
--   * Go opens the Supplies tab with the arrow on the Bubble Shampoo row's Buy while none is held (stage BUY), then on
--     its Use (stage USE); with none held and too few coins it leads to the next cat, to earn them (stage EARN);
--   * once the shampoo is ready the window closes and Go leads to the next cat (stage CAT);
--   * the goal counts only a hand wash that really spent a use (the fact FACT, sent by SpaService).
-- So that a new player can pay for the pack, the server tops their coins up to its price the moment the goal becomes
-- the current one, when they hold no Bubble Shampoo (topUp), as the opening gift does for Jo. Once a save: a save's
-- place only moves forward. Needs spaSupplies: with supplies off the old goal stays.
-- Switch shampooEarly (issue 4293; Derek 2026-12-24: "put the use bubble shampoo goal earlier too many reptitive builds
-- first, and make them buy something from the supplies section first also so they know how (not just get it from
-- market)"): the goal comes right after the play gift, ahead of the first builds (GuideRules.EARLY_LIST), and the goal
-- "Buy Bubble Shampoo" (BUY_STEP) comes just before it. Only a pack bought in the Supplies tab counts (the fact
-- BUY_FACT, sent by SupplyService); one got from the Market or a gift does not. The top up comes with the buy goal.
-- Switch shampooFirst (issue 4700; Derek 2026-12-25: "pressing go on the buy bubble shampoo quest step points at a cat
-- instead of the shop if not enough money", "instead of closing menu after purchase just has you click use for next
-- step after before it closes menu"): the first pack costs 10 coins (ShampooFirstRules), Go opens the Supplies tab
-- whatever the coins (toCat), and the tab stays open after the buy with the arrow on Use.
-- Pure, so tests/specs/ShampooGoalRules.spec.luau and ShampooEarly.spec.luau cover it.
local SupplyRules = require(script.Parent:WaitForChild("SupplyRules"))
local Wallet = require(script.Parent:WaitForChild("Wallet"))

local ShampooGoalRules = {}

ShampooGoalRules.FLAG = "shampooGoal"
ShampooGoalRules.STEP = "shampoo1" -- the goal's id in GuideRules
ShampooGoalRules.IN_PLACE_OF = "wash5" -- PATH's step it stands in for ("Upgrade the Brush" with toolLevels)
ShampooGoalRules.FACT = "shampoo" -- GuideRules.Facts: a hand wash that spent a Bubble Shampoo use
ShampooGoalRules.ITEM = SupplyRules.SHAMPOO
ShampooGoalRules.TEXT = "Use Bubble Shampoo on a cat"
ShampooGoalRules.PICTURE = "SupplyShampoo" -- SupplyViewRules.PICTURES: the Supplies row's own picture
ShampooGoalRules.COINS = 50
ShampooGoalRules.WINDOW = "Supplies" -- SupplyViewRules.WINDOW
ShampooGoalRules.EARLY_FLAG = "shampooEarly"
ShampooGoalRules.VISITOR_GONE_FLAG = "visitorGoalGone" -- (GuideRules.GONE) shampooEarly's buy goal takes its room
ShampooGoalRules.BUY_STEP = "shampooBuy" -- the buy goal's id in GuideRules
ShampooGoalRules.BUY_FACT = "shampooBuy" -- GuideRules.Facts: a pack of Bubble Shampoo bought in the Supplies tab
ShampooGoalRules.BUY_TEXT = "Buy Bubble Shampoo"
ShampooGoalRules.BUY_COINS = 30

ShampooGoalRules.FIRST_FLAG = "shampooFirst"

-- (switch questTen, issue 4759) The Main Quest's one shampoo quest, "Use Bubble Shampoo": done when Use is pressed, with
-- no wash in it. Go leads to Buy while none is held, then to Use on the same row.
ShampooGoalRules.USE_STEP = "shampooUse"

export type Stage = "buy" | "use" | "cat" | "earn"
local BUY: Stage, USE: Stage, CAT: Stage, EARN: Stage = "buy", "use", "cat", "earn"
ShampooGoalRules.BUY = BUY
ShampooGoalRules.USE = USE
ShampooGoalRules.CAT = CAT
ShampooGoalRules.EARN = EARN

type IsOn = (flag: string) -> boolean

-- Whether the goal stands in the guide: its own switch and the supplies it teaches.
function ShampooGoalRules.on(isOn: IsOn): boolean
	return isOn(ShampooGoalRules.FLAG) and isOn(SupplyRules.FLAG)
end

-- Whether the two shampoo goals come early: the switch, the shampoo goal itself, and the visitor goal off the track.
function ShampooGoalRules.early(isOn: IsOn): boolean
	return isOn(ShampooGoalRules.EARLY_FLAG)
		and isOn(ShampooGoalRules.VISITOR_GONE_FLAG)
		and ShampooGoalRules.on(isOn)
end

-- (shampooFirst) Whether the cheap first pack and the way through Buy and Use in one go are on.
function ShampooGoalRules.firstOn(isOn: IsOn): boolean
	return isOn(ShampooGoalRules.FIRST_FLAG) and ShampooGoalRules.on(isOn)
end

-- What a pack of Bubble Shampoo costs under the switches `isOn` (supplyShop makes it three times as much).
function ShampooGoalRules.price(isOn: IsOn): number
	local info = SupplyRules.info(ShampooGoalRules.ITEM, isOn(SupplyRules.SHOP_FLAG))
	return if info and info.price then info.price else 0
end

-- What the next pack costs the player whose attributes `get` reads: (shampooFirst) their first one has its own price.
local function priceFor(get: (name: string) -> unknown, isOn: IsOn): number
	if ShampooGoalRules.firstOn(isOn) and get(SupplyRules.FIRST_ATTRIBUTE) == true then
		return SupplyRules.firstPrice(get(Wallet.ATTRIBUTE))
	end
	return ShampooGoalRules.price(isOn)
end

ShampooGoalRules.priceFor = priceFor

-- The coins the server gives as the goal becomes current: what is missing for one pack, for a save that holds no
-- Bubble Shampoo. 0 for a save that has some or can already pay.
function ShampooGoalRules.topUp(coins: unknown, held: number, price: number): number
	if type(coins) ~= "number" or coins ~= coins or held > 0 or price <= 0 then
		return 0
	end
	return math.max(0, math.ceil(price - coins))
end

-- The words of the top up's notice.
function ShampooGoalRules.giftText(coins: number): string
	return `Gift: +{coins} coins for Bubble Shampoo`
end

-- Where the player is on the way to the goal. `get(name)` reads a Player attribute (the supplies held, the ready
-- ones and the coins).
function ShampooGoalRules.stage(get: (name: string) -> unknown, isOn: IsOn): Stage
	local held = SupplyRules.held(get(SupplyRules.ATTRIBUTE))[ShampooGoalRules.ITEM] or 0
	if held > 0 then
		local ready = SupplyRules.readyList(get(SupplyRules.READY_ATTRIBUTE))
		-- one ready item at a time without supplyStack: of a stored mix the first counts
		local isReady = if isOn(SupplyRules.STACK_FLAG)
			then table.find(ready, ShampooGoalRules.ITEM) ~= nil
			else ready[1] == ShampooGoalRules.ITEM
		return if isReady then CAT else USE
	end
	local coins = get(Wallet.ATTRIBUTE)
	if type(coins) == "number" and coins >= priceFor(get, isOn) then
		return BUY
	end
	return EARN
end

-- (questTen) Whether a save has used Bubble Shampoo: it is ready for a wash, or the first pack was bought and is used up.
function ShampooGoalRules.used(save: {
	supplies: { [string]: number }?,
	supplyReady: unknown?,
	shampooFirst: unknown?,
}): boolean
	local held = SupplyRules.count(save.supplies or {}, ShampooGoalRules.ITEM)
	if held <= 0 then
		return save.shampooFirst == true
	end
	return table.find(SupplyRules.readyList(save.supplyReady), ShampooGoalRules.ITEM) ~= nil
end

-- The stage for the goal `id`, or nil for another goal or with the goal switched off.
function ShampooGoalRules.stageFor(id: string?, get: (name: string) -> unknown, isOn: IsOn): Stage?
	if id == ShampooGoalRules.BUY_STEP and ShampooGoalRules.early(isOn) then
		-- (shampooEarly) a pack has to be bought, whatever is held already
		local coins = get(Wallet.ATTRIBUTE)
		return if type(coins) == "number" and coins >= priceFor(get, isOn) then BUY else EARN
	end
	if id == ShampooGoalRules.USE_STEP and isOn(SupplyRules.FLAG) then
		local stage: Stage = ShampooGoalRules.stage(get, isOn)
		if stage == CAT then
			return USE -- ready is done: never on to a cat
		end
		return stage
	end
	if id ~= ShampooGoalRules.STEP or not ShampooGoalRules.on(isOn) then
		return nil
	end
	return ShampooGoalRules.stage(get, isOn)
end

-- Whether Go leads to the next cat at `stage` and not to the Supplies tab: with the shampoo ready, and without
-- shampooFirst also while the coins are short.
function ShampooGoalRules.toCat(stage: Stage?, isOn: IsOn): boolean
	return stage == CAT or (stage == EARN and not ShampooGoalRules.firstOn(isOn))
end

-- The name of the button on the Supplies row the arrow is on at `stage` (UI/SupplyWindow's "Buy" and "Use"), or nil
-- where the way is not in the window.
function ShampooGoalRules.button(stage: Stage?): string?
	if stage == ShampooGoalRules.BUY then
		return "Buy"
	elseif stage == ShampooGoalRules.USE then
		return "Use"
	end
	return nil
end

return table.freeze(ShampooGoalRules)
