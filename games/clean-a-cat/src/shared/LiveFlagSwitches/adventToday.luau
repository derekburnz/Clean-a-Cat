--!strict
-- adventToday: (issue 3802, Derek 2026-12-21) only today's advent door can be opened, today being the US Eastern date
-- (door d from Dec d 00:00 ET to Dec d+1 00:00 ET), so yesterday's door is no longer claimable as it was under
-- adventTwoDays. Wins over adventTwoDays. Read by AdventRules.span in AdventService (the server's check) and
-- AdventController (the card, the booth button and the board).
return { default = "off" }
