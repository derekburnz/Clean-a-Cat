--!strict
-- strikeClear (issue 4301): the crossed out regular price on a Shop pass button is plain ink digits with a thin red
-- line on every screen, as smallFit draws it on a phone. Needs redStrike. Read by UI/ShopWindow. Go-live line:
-- docs/growth/go-live/strikeClear.md.
return { default = "off" }
