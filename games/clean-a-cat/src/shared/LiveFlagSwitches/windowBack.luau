--!strict
-- windowBack: (issue 2733, from the UI QA pass 2714) a window opened from inside another goes back to that window
-- when its X or a gamepad's B closes it (Pets > Crates, Crates > a crate's odds, Settings > Send feedback, Helpers > a
-- helper's look, Rename, pet or Lou's pass, Event Booth > Advent and Snow Globe); a tap outside still closes all.
-- Also the CatPass window shows no one-way Quests tab while passButton is on. Read by UI/init (WindowBackRules) and
-- UI/WindowTabs. Off by default.
return { default = "off" }
