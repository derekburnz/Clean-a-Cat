--!strict
-- treatsTidy: the 7 day treats board on the spa wall looks clean (issue 3726). Derek on dev, 2026-12-21: "7 day login
-- sign shows present symbol but inside wall" and "shows these buggy pink squares in certain angles also". The floating
-- present sat half a stud off the wall, so its camera-facing picture dipped into the wall from a side or low angle; it
-- now floats TreatsBoardRules.PRESENT_OUT studs out along the board's front. The pink squares were the model's bare
-- Stamp parts on taken days; they stay hidden and a taken day draws a paw in its card's corner instead
-- (client/Controllers/TreatsBoardController). Client only, nothing new paid, saved or sent.
return { default = "off" }
