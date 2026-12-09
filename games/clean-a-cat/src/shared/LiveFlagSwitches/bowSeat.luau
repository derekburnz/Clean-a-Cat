--!strict
-- bowSeat: (issue 2599, Derek 2026-12-09: "make sure the bow is not floating in the minigame") bows and wash tools on
-- the tool table rest on their stands (lowest point on the stand base) instead of hanging with their middle on the
-- stand spot (Shared/BowTableRules.seatDrop, Spa/BowTable, Spa/PickTool). Client only; with bowTable.
return { default = "off" }
