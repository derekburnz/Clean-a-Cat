--!strict
-- claimAllMiddle (issue 3512): one Claim all look, UI/ClaimAllButton. The Quests window's Awards Claim all is centred
-- with its red count fully on screen (it sat alone in the right corner, the count cut off), and the Cat Index gets the
-- same green Claim all row over its banner while two or more steps wait on any page. Needs claimAll. Read by
-- UI/ClaimAllButton, UI/QuestTabs and UI/CatIndex. Client only: the server pays as before (ClaimAllService).
return { default = "off" }
