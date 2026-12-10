--!strict
-- edgeRoom (issue 2764, UI QA round 2): a small "more below" mark (UI/MoreBelow, rules in shared/MoreBelowRules) at
-- the foot of the Index side panel and the Looks grid while more waits below; the Index side panel's picture shrinks
-- so its words fit on a short screen; the Crates cards keep more room from the window's sides (UI/CrateShelf); the
-- Upgrade window's green "something to buy" dot sits clear of its tab word (UI/BuildWindow). Off by default.
return { default = "off" }
