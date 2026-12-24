--!strict
-- goAfford: a goal's yellow arrow waits until the player can pay for what it points at (issue 4295, Derek 2026-12-24:
-- "don't keep showing arrow pointing to build for cat hotel unless they can afford it"). Go still opens the window on
-- the row. Needs goArrow. Read by Controllers/GuideController and FirstTaskController (GoAffordRules). Client only.
return { default = "off" }
