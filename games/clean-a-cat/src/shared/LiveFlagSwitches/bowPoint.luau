--!strict
-- bowPoint: (issue 3736) the bow table's bow shows its own yellow Highlight (bowTableSeen with bowShow's fill) in place
-- of bowRim's yellow copy, which the wash screen hid down to a blob beside the bow, and bowShow's arrow over the bow is
-- bigger and higher, clear of the show-how finger. Read by Spa/BowTable (Shared.BowRimRules). Client only, cosmetic.
return { default = "off" }
