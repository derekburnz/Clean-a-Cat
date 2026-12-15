--!strict
-- emptyMatHide: (issue 3131, Derek 2026-12-13) a counter place mat with no cat on it is hidden on the server
-- (Transparency 1) and shows again when a customer sets their cat down there (CounterMatService,
-- FigureService.seatedPlaces, CounterRules.matPlace). Off: every mat shows as before.
return { default = "off" }
