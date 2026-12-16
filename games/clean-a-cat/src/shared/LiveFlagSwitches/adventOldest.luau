--!strict
-- adventOldest: (issue 3289, Derek 2026-12-16) with two advent doors waiting (adventTwoDays) the card's top line and
-- its OPEN button take the older door first, not the newest. Read by UI/AdventCard (AdventViewRules.ready). Client
-- only; the server opens whichever waiting door is asked, as before.
return { default = "off" }
