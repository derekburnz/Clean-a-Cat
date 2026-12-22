--!strict
-- signClear: the town stands' floating names keep off the HUD and match their windows (issue 3894): a name that would
-- stand over a HUD button, the coins, the goal card or the top bar hides until it is clear again, and the Ideas Board
-- reads What's new, the booth Winter Bells while the event runs (else Event Booth) and the mailbox Send feedback. Read
-- by StationTitleController; needs stationLayout on.
return { default = "off" }
