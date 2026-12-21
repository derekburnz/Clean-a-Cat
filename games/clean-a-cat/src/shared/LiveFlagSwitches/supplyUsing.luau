--!strict
-- supplyUsing: (issue 3729, Derek 2026-12-21: "instead of ready for supply show using") the Supplies window's green
-- chip on an item in use reads "✓ Using", not "✓ Ready" (UI/SupplyWindow); client only; off by default
return { default = "off" }
