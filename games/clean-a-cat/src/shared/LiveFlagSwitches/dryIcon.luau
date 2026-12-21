--!strict
-- dryIcon: (issue 3706, live bug hunt 2026-12-20) while the cat is blow dried (the dry runs in the bow's stage), the
-- step list's current row and the step line show the dryer's picture beside "Dry!", not the bow's
-- (KidWordsRules.icon, UI/HUD); client only; off by default
return { default = "off" }
