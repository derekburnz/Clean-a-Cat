--!strict
-- smallFit: (issue 3888, Derek 2026-12-22, Studio bug run on a 705 x 338 phone) every word and amount in five windows
-- can be read on a small phone. Play gifts puts a card's amount beside its picture where the pill covered it; Index
-- and Quests use the screen's whole height; the Shop's struck price, "i" and "Save N Robux" stand clear; the CatPass
-- names wrap whole. On a PC the Christmas Pass's crown stands clear of "Next big reward". Client only: UI/SmallFit
-- (smallFit) and shared/SmallFitRules. Off: nothing changes.
return { default = "off" }
