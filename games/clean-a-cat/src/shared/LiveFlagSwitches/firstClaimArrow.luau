--!strict
-- firstClaimArrow: the yellow arrow on the first quest's Claim (issue 4475; the ad players check of 2026-12-25, issue
-- 4472: the clearest drop was between the first paid wash and the first quest). With questTapClaim a finished quest
-- waits for a tap, and after the first customer's recap every guide led to the next cat, none to that Claim. Now the
-- arrow points at the card with that Claim, one tap all over, until it is tapped. Rules: ClaimPointRules; ClaimPointController holds the arrow
-- (UI/GuideArrow). Needs questTapClaim; arrowClear places it clear of buttons and words. Client only. First session
-- change.
return { default = "off" }
