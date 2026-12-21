--!strict
-- DirtStepRules (switch dirtSteps, issue 3804). Derek on 2026-12-21: "don't always give the full minigames for less
-- dirty cats ... rarer/dirtier cats making it have more steps ... (always make some mandatory like the
-- bow/camera/scrubbing dirt) more like make the drying/perfume/nail clipping steps not mandatory". The scrub, the
-- foam and rinse, the brush, the bow and the photo stay on every wash. The extras come with the cat's dirt level
-- (DirtRules, 1 to 4; rarer cats roll dirtier):
--   level 1: none
--   level 2: the dry
--   level 3: the dry and the claws (the claws already come at 3 and 4: DirtRules.EXTRA_NEEDS)
--   level 4: the dry, the claws and the perfume
-- Epic, Legendary and special cats keep their perfume at any level (rareSteps, LaterStepRules.perfumed). A cat with no
-- level (dirtLevels off, or the opening's kitten) keeps the steps it had. Looks on the player's device only, like the
-- dry and the perfume always were: the server's order, timing checks and pay do not change. Pure, so
-- tests/specs/DirtStepRules.spec.luau covers it; ScrubController asks it.
local DirtStepRules = {}

DirtStepRules.FLAG = "dirtSteps"
DirtStepRules.DRY_FROM = 2 -- the lowest dirt level that gets the dry
DirtStepRules.PERFUME_FROM = 4 -- the lowest dirt level that gets the perfume, whatever its rarity

-- A level as a whole number 1 to 4, else nil.
local function levelOf(level: unknown): number?
	if type(level) ~= "number" or level ~= level or level % 1 ~= 0 or level < 1 or level > 4 then
		return nil
	end
	return level
end

-- Does this wash have the dry? `on` is the switch; with it off, or no level, every wash dries as before.
function DirtStepRules.dries(level: unknown, on: boolean): boolean
	local known = levelOf(level)
	if not on or known == nil then
		return true
	end
	return known >= DirtStepRules.DRY_FROM
end

-- Does this wash get the perfume for its dirt alone? `rare` is LaterStepRules.perfumed's answer (the rarity's
-- perfume), which always wins. Never the kitten (`mascot`).
function DirtStepRules.perfumes(
	level: unknown,
	rare: boolean,
	mascot: boolean,
	on: boolean
): boolean
	if rare then
		return true
	end
	local known = levelOf(level)
	return on and not mascot and known ~= nil and known >= DirtStepRules.PERFUME_FROM
end

return table.freeze(DirtStepRules)
