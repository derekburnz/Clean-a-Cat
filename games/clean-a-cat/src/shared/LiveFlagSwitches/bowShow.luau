--!strict
-- bowShow (issue 3326; Derek on dev, 2026-12-16: "the bow should be highlighted outline so it knows where to grab it
-- from and when picked up where to drag"): before a grab the bow on the table has a bold yellow outline with a soft
-- fill and a bobbing arrow over it, and the spot on the cat is faint; while the bow is held the spot on the cat is
-- the bold one, with a pulsing ring round it, and the table mark goes. Needs bowGuide (the spot) and bowTableSeen
-- (the bow's outline). Client only. Read by Spa/BowGuide and Spa/BowTable (Shared.BowShowRules).
return { default = "off" }
