--!strict
-- luckBar: (issue 2548; Derek 2026-12-09: the crate luck counter "is not obvious, make that more clear") the crate
-- window's luck counter as a bar that fills as crates open, with the Epic prize picture (a lilac circle with a star)
-- at its end and one line over it, "Epic or better in 6 crates" or "Next crate: Epic or better!"; when the next
-- crate is the sure one the bar is full and gold and the prize pulses. The rule itself does not change
-- (CrateRules.LUCK_*). Needs crateLuck, crateTypes and crateWindow (UI/CrateWindow, CrateViewRules.luckWords and
-- luckFill); client only; off by default
return { default = "off" }
