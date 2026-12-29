--!strict
-- crateNotes (issue 5137, Derek 2026-12-29: "too many crate popups around steps 8-10 that stop you from playing game ...
-- just have it be a side popup on screen thats like +1 "name" crate on side but doesnt stop u from playing"): a crate
-- the player gets shows as a small note under the goal card, "+1 Royal Crate" with its picture, that takes no press and
-- goes by itself. No big pop up comes for it, whoever gave it. CrateNoteRules, read by UI/CrateNote, UI/init,
-- Controllers/CrateNoteController and Controllers/CrateController. First session. Client only; needs pets and crateMenu.
return { default = "off" }
