--!strict
-- recapStars: (issue 4762; Derek 2026-12-27: "make the stars score bigger better looking and more obvious for the
-- reward cards after wash even it means that the score breakdown needs to have a scroll bar to go through it all (or
-- can remove some of the bloat pop-ups for score)") the wash card's five stars are more than twice as big, gold with a
-- dark edge, or a grey empty star, and fill in one after another with a rising chime and a burst at five of five. The
-- small bonus rows are joined into one, and rows past the card's room scroll. Claim! is as quick as before. Client
-- only, nothing paid or sent: RecapStarsRules, UI/RecapStars, UI/Recap. Needs recapTidy, recapMiddle and recapCalm.
-- Off: nothing changes.
return { default = "off" }
