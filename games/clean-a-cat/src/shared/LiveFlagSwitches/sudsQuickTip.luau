--!strict
-- sudsQuickTip: (issue 2595, Derek 2026-12-09: "no need for a show me on every spudds text pop up its already showing
-- them pretty much so can just make it a quick text pop up telling the people who will read what to do") every Suds
-- help card is a quick tip: a picture of the thing, the words and "OK!" that only closes. The trail and Suds's point
-- start as the card shows, nothing opens by itself, and the card goes by itself after BubbleRules.QUICK_SECONDS
-- (BubbleRules, UI/SudsBubble, BubbleController). First session, client only.
return { default = "off" }
