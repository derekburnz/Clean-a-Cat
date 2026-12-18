--!strict
-- oneList: (issue 3496; Derek 2026-12-17: "the tasks for minigames should just be a standard side list like I said
-- that does whatever needed like before not mixes of sometimes tasks appearing on top just one consistent way of
-- showing") the wash's side task list is the only step display on every screen and every step: the top step line
-- hides while the list shows, a phone gets the list with picture, word and tick (a phone size row, not pictures
-- alone), the bow step keeps the same list, the current row says the live word (Rinse!, Dry!) and the tool tray loses
-- its ticks. Client only: UI/HUD, UI/HUD/StepList. Needs washChecklist (and kidWords for the short words on a phone).
-- Off: as before.
return { default = "off" }
