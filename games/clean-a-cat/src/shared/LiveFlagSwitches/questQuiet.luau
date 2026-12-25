--!strict
-- questQuiet: a finished daily or weekly quest shows no "Quest done" pop-up in the middle of the screen (issue 4635;
-- Derek 2026-12-25). It still pays by itself; the coins go up and the Quests window shows it done. Rules:
-- QuestQuietRules; UI.toast asks. Client only.
return { default = "off" }
