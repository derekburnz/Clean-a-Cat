--!strict
-- claimAllTop (issue 3597): the Cat Index's green Claim all sits at the top right, at the end of the tabs and goals
-- row, with its red count inside the button, instead of in its own row under the tabs (Derek, 2026-12-19). The cards
-- get that row's room back. Needs claimAll and claimAllMiddle. Read by UI/ClaimAllButton and UI/IndexTabs. Client
-- only: the server pays as before (ClaimAllService).
return { default = "off" }
