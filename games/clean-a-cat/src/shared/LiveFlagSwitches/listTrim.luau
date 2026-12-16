--!strict
-- listTrim: (issue 3361; Derek 2026-12-16: "the menu on the left tracking steps can possibly have the completed steps
-- fade out and the rest shift upward that way the list never gets too long to be on the screen overlapping where the
-- camera is on the scene") in the wash's tick list a finished step keeps its tick for half a second, then its row
-- fades, folds shut and leaves, and the rows under it move up; a list first drawn mid-wash holds only the steps left.
-- At once with Reduced Motion. Client only: UI/HUD/StepList. Needs washChecklist. Off: done rows stay, ticked.
return { default = "off" }
