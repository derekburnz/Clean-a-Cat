--!strict
-- ShampooOnRules: Bubble Shampoo turns on as it is bought, and the wash shows it (switch shampooOn, issue 5159; Derek
-- 2026-12-29: "if they purchase it, it auto turns on use and maybe change the color of foam ... this way they know its
-- working and they feel it").
--   * SupplyService readies it with the pack, beside whatever else is ready, so no press on Use is needed. Uses that
--     come as a gift still wait for Use, but (switch shampooGift, issue 5353) on the quest "Use Bubble Shampoo".
--   * while it is ready Foam up is mint, the colour of the tub in its picture: the tool in the hand (TOOL), the step's
--     picture (ICON) and the foam on the cat (Effects/FoamCoat, FoamDrop). Without it all of that is as before.
-- tests/specs/ShampooOn.spec.luau covers it.
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
local SupplyRules = require(script.Parent:WaitForChild("SupplyRules"))

local ShampooOnRules = {}

ShampooOnRules.FLAG = "shampooOn"
ShampooOnRules.GIFT_FLAG = "shampooGift"
ShampooOnRules.TOOL = "CleanACat_Tool_ShampooMint"
ShampooOnRules.ICON = "SupplyShampoo"
-- In step with FoamCoat.SOFT_TONES: the most common first, the palest last.
ShampooOnRules.TONES = table.freeze({
	Color3.fromRGB(158, 238, 208),
	Color3.fromRGB(140, 228, 194),
	Color3.fromRGB(190, 247, 226),
})
ShampooOnRules.BUBBLE = Color3.fromRGB(170, 245, 218)

-- Whether Bubble Shampoo is on for the ready value `ready` (SupplyRules.READY_ATTRIBUTE).
function ShampooOnRules.shows(ready: unknown, isOn: (string) -> boolean): boolean
	if not isOn(ShampooOnRules.FLAG) or not isOn(SupplyRules.FLAG) then
		return false
	end
	local at = table.find(SupplyRules.readyList(ready), SupplyRules.SHAMPOO)
	return at ~= nil and (at == 1 or isOn(SupplyRules.STACK_FLAG))
end

-- The same for a player (another player's too: the server's attributes reach every device).
function ShampooOnRules.wears(player: Player?): boolean
	return player ~= nil
		and ShampooOnRules.shows(player:GetAttribute(SupplyRules.READY_ATTRIBUTE), LiveFlags.isOn)
end

return table.freeze(ShampooOnRules)
