--!strict
-- QuestQuietRules (switch questQuiet, issue 4635; Derek 2026-12-25: "remove the giant quest pop-ups from the middle of
-- the screen. The quest done."). A finished daily or weekly quest shows no notice: neither the bubble nor the big
-- popup, also when the same line names a crate or supplies. The coins in the pill go up and the Quests window shows it
-- done. Every other notice stays, and so do the Main Quest card's Done! and its coins.
-- Pure, so tests/specs/QuestQuietRules.spec.luau covers it; UI.toast asks it.
local WashTidyRules = require(script.Parent:WaitForChild("WashTidyRules"))

local QuestQuietRules = {}

QuestQuietRules.FLAG = "questQuiet"

-- Whether the notice `text` is dropped.
function QuestQuietRules.drops(text: string, isOn: (flag: string) -> boolean): boolean
	return isOn(QuestQuietRules.FLAG) and WashTidyRules.isQuest(text)
end

return table.freeze(QuestQuietRules)
