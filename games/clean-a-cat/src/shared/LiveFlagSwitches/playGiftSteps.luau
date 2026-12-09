--!strict
-- playGiftSteps (issue 2550, Derek 2026-12-09: the play gifts "are not very clear as to what they actually are ...
-- don't just do up to 30 minutes"): the Play gifts ladder of ten gifts at 1, 5, 10, 15, 20, 25, 30, 40, 50 and 60
-- minutes (PlayGiftRules.HOUR_STEPS, after Derek's Cat Cafe daily gifts), each saying what it gives under its
-- picture (PlayGiftViewRules.what). Read by PlayGiftRules.steps (server and client) and UI/PlayGiftCard and
-- UI/PlayGiftLadder. The save keeps its count of gifts taken today, so a flip mid-day carries it over.
-- Go-live line: docs/growth/go-live/playGiftSteps.md.
return { default = "off" }
