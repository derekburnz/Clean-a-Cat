--!strict
-- QuestFinaleRules (switch questFinale, issue 4761; Derek 2026-12-27: "if they manage to complete all 10 quests then
-- can show them a final cutscene and be like "Create the best Spa!", and then rest of game is whatever they want to do
-- self guided"): when the last of the ten Main Quests pays, and when its scene may play. The spec is
-- docs/design/clean-a-cat/features/main-quest-ten.md, "After quest 10".
--
--   server  GuideService marks the save DUE and gives one Royal Crate as the tenth quest is paid, never when it is
--           passed. The crate comes with the pay, so a skip or a lost connection loses nothing. While the mark is DUE
--           the player has ATTRIBUTE; the device's REMOTE as the scene begins makes it SEEN for good.
--   client  MainQuestPayController plays the scene (Effects/QuestFinale) once the player has been free for HOLD seconds.
--           A player who leaves before it began gets it at a later join; one who leaves in the middle does not.
--
-- Pure, so tests/specs/QuestFinale.spec.luau covers it.
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local GuideRules = require(script.Parent:WaitForChild("GuideRules"))

local QuestFinaleRules = {}

QuestFinaleRules.FLAG = "questFinale"
QuestFinaleRules.ATTRIBUTE = "QuestFinaleDue"
QuestFinaleRules.REMOTE = "ReportQuestFinale"
QuestFinaleRules.DUE = "due" -- save.questFinale: paid, the scene has not begun yet
QuestFinaleRules.SEEN = "seen" -- it has begun once
QuestFinaleRules.CRATE = CrateRules.ROYAL_KIND
QuestFinaleRules.CRATES = 1
QuestFinaleRules.HOLD = 1 -- seconds the player is free before it plays: the tenth quest's own coins fly first
QuestFinaleRules.HOME_GAP = 8 -- studs out from the own plot's box where it still plays (the forecourt)

-- What a player reads: the big words, and the crate under them.
QuestFinaleRules.WORDS = "Make the best spa!" -- Derek, 2026-12-29

function QuestFinaleRules.prize(): string
	return `+{QuestFinaleRules.CRATES} {CrateRules.nameOf(QuestFinaleRules.CRATE)}`
end

function QuestFinaleRules.icon(): string
	return CrateRules.icon(QuestFinaleRules.CRATE)
end

function QuestFinaleRules.on(isOn: (flag: string) -> boolean): boolean
	return isOn(QuestFinaleRules.FLAG) and GuideRules.tenOn(isOn)
end

-- Whether the step `id`, paid at place `at`, is the last of the ten. The older lists have a Cat Hotel step too: only
-- a place on the ten's own list counts.
function QuestFinaleRules.last(id: string, at: number): boolean
	local list, base = GuideRules.listAt(at)
	return base == GuideRules.TEN_BASE and list[#list].id == id
end

-- Whether that pay starts the finale for a save whose mark is `mark`: once a save.
function QuestFinaleRules.starts(
	mark: unknown,
	id: string,
	at: number,
	isOn: (flag: string) -> boolean
): boolean
	return mark == nil and QuestFinaleRules.on(isOn) and QuestFinaleRules.last(id, at)
end

-- Whether the scene still has to play for a save whose mark is `mark`.
function QuestFinaleRules.due(mark: unknown, isOn: (flag: string) -> boolean): boolean
	return mark == QuestFinaleRules.DUE and QuestFinaleRules.on(isOn)
end

-- What the player's device sees now. Any true keeps the scene waiting.
export type Look = {
	loading: boolean, -- the join's loading screen is up
	menu: boolean, -- a window, the recap card, the dim step or a reward pop-up is up
	quest: boolean, -- the tenth quest's card still has to show its pay
	washing: boolean, -- a wash is under way, or its recap is on the way
	carrying: boolean, -- a cat is in the arms
	scene: boolean, -- another scene has the camera or waits for it (the Cat Hotel's own finish)
	away: boolean, -- the player is not at their own spa
}

-- Since when the player is free, after a look at `now`: `since` kept while they are, nil when they are not.
function QuestFinaleRules.track(since: number?, look: Look, now: number): number?
	if
		look.loading
		or look.menu
		or look.quest
		or look.washing
		or look.carrying
		or look.scene
		or look.away
	then
		return nil
	end
	return since or now
end

function QuestFinaleRules.ready(since: number?, now: number): boolean
	return since ~= nil and now - since >= QuestFinaleRules.HOLD
end

return table.freeze(QuestFinaleRules)
