--!strict
-- claimWait: the custom event claim_wait (issue 4486): how long a finished main quest waited for its Claim, or that the
-- player left with it waiting (ClaimWaitRules, server/Services/GuideService). Analytics only. Needs questTapClaim.
return { default = "off" }
