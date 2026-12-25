--!strict
-- topScrolls (issue 4591): on a phone the top line of the Snow Globe window (chances, Odds, bells) and of the Winter
-- Bells window (end date, bells) is the first row of the list and scrolls away with it, so the cards get its room.
-- Needs eventClear. Client only, read by UI/TopScroll.
return { default = "off" }
