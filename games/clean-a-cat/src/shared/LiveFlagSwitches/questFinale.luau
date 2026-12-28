--!strict
-- questFinale: (issue 4761, Derek 2026-12-27: "if they manage to complete all 10 quests then can show them a final
-- cutscene and be like "Create the best Spa!"") the pay of the tenth Main Quest also gives one Royal Crate and, at the
-- next calm moment, a scene of about 6 seconds plays once a save: the player's own spa from the street and from inside,
-- confetti, a cheer and the big words, with a Skip button (QuestFinaleRules, GuideService, Effects/QuestFinale,
-- UI/QuestFinaleCard). Needs questTen; a save that passed the tenth quest without being paid for it never gets it.
-- Writes the save field questFinale. Off by default
return { default = "off" }
