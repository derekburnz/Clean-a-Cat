--!strict
-- recapClaim: (issue 3333; Derek 2026-12-16: "don't make the grab next cat actually go and do it just change that
-- button to be like a claim! for the rewards card and perhaps highlights next cat if thats their current task") the
-- recap card's green button says "Claim!" and only closes the card: no walk to the next cat. The waiting cats' faces
-- (recapPick) still fetch the cat tapped. After a Claim the goal Go's marker shows over the next cat when the goal is
-- a wash, bow or visitor goal (needs guideGo for the marker). Client only, nothing paid or sent: RecapClaimRules,
-- UI/Recap, RecapController. Off: nothing changes.
return { default = "off" }
