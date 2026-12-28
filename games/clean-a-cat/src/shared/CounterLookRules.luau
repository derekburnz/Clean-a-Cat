--!strict
-- CounterLookRules (switch counterLooks, issue 3769; Derek 2026-12-21: "certain decor like gingerbread counter only show
-- on one side it should change the entire look"): a worn counter look dresses the whole counter, not only the fronts its
-- model brings. Every visible piece of the plot's counter (the wall counter, or the plot's own) and of a built Counter
-- tier takes the look's colours: light pieces (cream tops, panels) its icing colour, the rest its body colour. Metal and
-- glass pieces (the desk bell) and the invisible barriers and the cats' mats keep their own. Pure; server
-- Util/CounterLook paints and gives the colours back. tests/specs/CounterLookRules.spec.luau covers it.
local CounterLookRules = {}

CounterLookRules.FLAG = "counterLooks"

export type Look = { body: Color3, icing: Color3 }

-- The counter looks, by worn theme item, with the colours of their own fronts.
CounterLookRules.LOOKS = table.freeze({
	GingerbreadCounter = table.freeze({
		body = Color3.fromRGB(201, 138, 75), -- the gingerbread fronts' biscuit
		icing = Color3.fromRGB(255, 249, 242), -- their icing dots
	}) :: Look,
}) :: { [string]: Look }

CounterLookRules.LIGHT = 225 -- a piece whose every channel is at least this (0 to 255) ...
CounterLookRules.GREY = 40 -- ... and whose channels differ by no more than this reads as light: it takes the icing

-- The worn look `item`'s counter colours, or nil for a look that is not a counter look.
function CounterLookRules.look(item: string?): Look?
	if item == nil then
		return nil
	end
	return CounterLookRules.LOOKS[item]
end

-- Whether the plot's child `name` holds counter pieces: the wall counter's model, the plot's own counter pieces, or
-- (in the catalogue folder) a built Counter tier, named `Counter<n>_<spot>`.
function CounterLookRules.isCounter(name: string, wallAsset: string): boolean
	return name == wallAsset
		or string.match(name, "^Counter%d+_") ~= nil
		or string.match(name, "_Counter$") ~= nil
		or string.match(name, "_CounterPlace%d+$") ~= nil
end

-- Whether a part called `name` inside a counter is left as it is: a barrier, a cat's mat or the bell.
function CounterLookRules.skipped(name: string): boolean
	return string.match(name, "_Barrier$") ~= nil
		or string.match(name, "_CounterMat%d+$") ~= nil
		or string.match(name, "_PickupMat$") ~= nil
		or string.match(name, "_Counter_Decor$") ~= nil
		or string.match(name, "^CleanACat_Area_SpaCounterWall_Decor$") ~= nil
end

-- The colour a counter piece of `color` and `material` takes under `look`, or nil to keep its own (metal, lit gold, glass).
function CounterLookRules.colorFor(look: Look, color: Color3, material: Enum.Material): Color3?
	if
		material == Enum.Material.Metal
		or material == Enum.Material.Neon -- its gold, lit since issue 4873
		or material == Enum.Material.Glass
		or material == Enum.Material.DiamondPlate
	then
		return nil
	end
	local r, g, b = color.R * 255, color.G * 255, color.B * 255
	local low = math.min(r, g, b)
	local high = math.max(r, g, b)
	if low >= CounterLookRules.LIGHT - 0.5 and high - low <= CounterLookRules.GREY + 0.5 then
		return look.icing
	end
	return look.body
end

return CounterLookRules
