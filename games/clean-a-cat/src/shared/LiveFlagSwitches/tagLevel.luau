--!strict
-- tagLevel (issue 3911; Derek 2026-12-22: "cat bubbles are still not all at the same height"): the face bubble and
-- heart bar over every waiting counter cat hang in one row. Before, every second place was lifted so bars would not
-- collide; now bars close together on screen are drawn narrower instead (shared/CounterCardRules.barRoom and slimPx;
-- CounterCardController rowOf and fitBars). Best with tagSteady, which holds them still through poses. This device
-- only, nothing on the server. Off: every second place is lifted as before.
return { default = "off" }
