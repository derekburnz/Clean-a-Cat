--!strict
-- EquipPointRules (switch bestPoint, issue 4168; Derek 2026-12-23: "also add a context tutorial after they finish up
-- with opening crates to just point at equip best next time they open pet menu"): when the yellow arrow
-- (UI/GuideArrow) stands beside the Pets window's Equip Best button. It shows only while all of these hold:
--   * the save is loaded and has no MARK yet (the player has never pressed Equip Best with the arrow's switch on)
--   * Hints are on (Settings)
--   * the player holds no crate still to open: the crates come first, as he asked
--   * the Pets window shows its Equip Best button, with nothing over it, and a press would move a pet (the best are
--     not all on yet)
--   * no other caller holds the arrow (the tutorial's, a goal's Go, a ready build's)
-- A press on Equip Best saves MARK the way a shown bubble is saved (BubbleRules.MARKS, ReportBubbleSeen), so the
-- arrow never comes back, also after a rejoin. Until then it comes back each time the window opens. It opens and
-- presses nothing and takes no touch. Pure, so tests/specs/EquipPointRules.spec.luau covers it;
-- EquipPointController asks it.
local EquipPointRules = {}

EquipPointRules.FLAG = "bestPoint"
EquipPointRules.MARK = "equipBest" -- one of BubbleRules.MARKS
EquipPointRules.WINDOW = "Pets"

export type Facts = {
	on: boolean, -- the switch
	seen: { [string]: boolean }?, -- the save's marks (BubbleRules.unpack); nil until the save loads
	pressed: boolean, -- Equip Best was pressed in this session
	hints: boolean, -- the player's Hints setting
	crates: number, -- crates held, still to open
	target: boolean, -- the button shows and a press would move a pet
	free: boolean, -- no other caller's arrow is up
}

-- Whether the mark is still owed: the save is known and the player has not pressed Equip Best yet.
function EquipPointRules.owed(seen: { [string]: boolean }?, pressed: boolean): boolean
	return seen ~= nil and seen[EquipPointRules.MARK] ~= true and not pressed
end

function EquipPointRules.due(facts: Facts): boolean
	return facts.on
		and EquipPointRules.owed(facts.seen, facts.pressed)
		and facts.hints
		and facts.crates <= 0
		and facts.target
		and facts.free
end

return EquipPointRules
