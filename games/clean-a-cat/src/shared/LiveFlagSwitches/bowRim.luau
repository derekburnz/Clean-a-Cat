--!strict
-- bowRim: the bow on the bow step's side table gets a yellow rim of its own shape with no Highlight (issue 3499),
-- since bowShow's Highlight outline does not draw on Derek's device. Client only, cosmetic. Read by Spa/BowTable
-- (Shared.BowRimRules).
return { default = "off" }
