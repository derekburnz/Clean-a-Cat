--!strict
-- supplyCountByUse: (issue 4203, Derek 2026-12-23: "put the amount of supplys beside use") in the Supplies window
-- each item's held count ("x7") stands right beside its Use button, in the same place on every row, not after the
-- item's name (UI/SupplyWindow, SupplyViewRules.COUNT_FLAG); client only; off by default
return { default = "off" }
