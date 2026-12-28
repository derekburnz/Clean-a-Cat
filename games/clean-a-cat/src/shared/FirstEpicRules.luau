--!strict
-- FirstEpicRules: a new player's first customer after Suds brings an Epic cat (switch firstEpic, issue 4732; Derek
-- 2026-12-27: "make the first cat after spuds a scripted epic or better cat customer so players get hyped and want to
-- stay"). It was always a common one.
--   * Always the same cat (KIND), so the moment can be checked on every device. It is a present, not a roll: the
--     chance board still shows the chances of every cat after it.
--   * The wash is the one the common cat had: DirtRules.TUTORIAL's level 1, no dry, and no perfume, which an Epic
--     gets at any other time (LaterStepRules.perfumed). So the second wash of a new player is no longer than before.
--   * It is paid as an Epic. The Grand opening gift (WorkerRules.openingGift) tops the player up to Jo's price as
--     before, so the first buys come in the same order.
--   * A save that has served a customer (stars) never gets it again. One that leaves before it washed him gets him on
--     the next join.
-- The server names the cat on the Player (ATTRIBUTE) from the moment it joins the line until it is paid for; the
-- devices read that for the glow, the arrow's words and the steps.
-- Pure, so tests/specs/FirstEpicRules.spec.luau covers it.
local CarryRules = require(script.Parent:WaitForChild("CarryRules"))
local FirstTakeRules = require(script.Parent:WaitForChild("FirstTakeRules"))

local FirstEpicRules = {}

FirstEpicRules.FLAG = "firstEpic"
FirstEpicRules.RARITY = "Epic"
FirstEpicRules.KIND = "Galaxy" -- the midnight cat with the planet and the glowing stars
FirstEpicRules.ATTRIBUTE = "FirstEpicCat" -- Player attribute: the cat's kind while it waits or is washed, else nil
FirstEpicRules.SAY = "Take the Epic cat" -- the first arrow's words, and the finger's at the Take button

-- The glow, once, as the cat can be taken; then a soft sparkle every SPARKLE_EVERY seconds until it is taken.
FirstEpicRules.LOOK_EVERY = 0.25 -- seconds between two looks for it
FirstEpicRules.SPARKLE_EVERY = 2.5
-- Studs over the cat's take point (by its feet) where the sparkles come from: over its ears. From 0.8 they started
-- inside its head and nobody saw them (issue 4834).
FirstEpicRules.UP = 2.2

-- The cat, from the Epic cats in the game now (CatRules.roster): KIND, or the first of them while KIND is not in.
function FirstEpicRules.kind(epics: { string }): string?
	return if table.find(epics, FirstEpicRules.KIND) then FirstEpicRules.KIND else epics[1]
end

-- Whether the cat is still owed to a save with `stars` (nil: not loaded): nobody served yet, and the cat out now
-- (`out`: at the door, in the arms or in the tub) is not already it.
function FirstEpicRules.due(on: boolean, stars: number?, kind: string?, out: string?): boolean
	return on and stars ~= nil and stars <= 0 and kind ~= nil and out ~= kind
end

-- Whether a cat of `kind` is the one the server named (`attribute`, as read from the Player).
function FirstEpicRules.isCat(on: boolean, attribute: unknown, kind: unknown): boolean
	return on and type(kind) == "string" and attribute == kind
end

-- What the task `id` says while this cat waits (ShowHowRules.TASK_SAY's ids); nil: its own words. `attribute` reads one
-- of the Player's.
function FirstEpicRules.sayFor(
	id: string?,
	attribute: (string) -> unknown,
	isOn: (string) -> boolean
): string?
	local its = id == FirstTakeRules.TASK
		and FirstEpicRules.isCat(
			isOn(FirstEpicRules.FLAG),
			attribute(FirstEpicRules.ATTRIBUTE),
			attribute(CarryRules.KIND_ATTRIBUTE)
		)
	return if its then FirstEpicRules.SAY else nil
end

-- Its needs: `needs` (its rarity's and its dirt's) without the wet coat only a rarer cat has.
function FirstEpicRules.needs(needs: { string }): { string }
	local out: { string } = {}
	for _, need in needs do
		if need ~= "wet" then
			table.insert(out, need)
		end
	end
	return out
end

return table.freeze(FirstEpicRules)
