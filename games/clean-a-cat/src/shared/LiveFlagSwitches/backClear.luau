--!strict
-- backClear: (issue 3344, Derek on live 2026-12-16) a put back right after a take: the customers who had started to
-- step up step back at once, and the returning customer is drawn at their place once it is clear
-- (FigureService.redrawInPlace, CounterRules.backWait), so two customers never stand in one place. Needs backStands.
return { default = "off" }
