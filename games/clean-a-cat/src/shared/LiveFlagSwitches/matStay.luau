--!strict
-- matStay: every counter place's mat always shows, with a cat on it or not (issue 4192, Derek 2026-12-23). While on,
-- CounterMatService hides no mat even with emptyMatHide on (CounterRules.matsHide) and puts hidden ones back. Server
-- only, no remote, no save, no new parts. Off: emptyMatHide hides empty mats as before.
return { default = "off" }
