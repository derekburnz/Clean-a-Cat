--!strict
-- washTidy: the wash screen's small faults put right (issue 3893, Studio bug run 2026-12-22): the Dry picture is there
-- the first time and has its own row, the bow on the table is bigger and no longer pale, Give up sits in the corner
-- clear of the tub, and a finished quest's line waits for the recap card to close (Shared.WashTidyRules; UI/Preload,
-- UI/HUD, Spa/BowTable, UI/HUD/GiveUpButton, UI/init). Client only. Touches the first session.
return { default = "off" }
