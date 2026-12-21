--!strict
-- pawLess (issue 3777, Derek 2026-12-21): the pink paw picture only for expedition difficulty (and real paw prints);
-- every other place draws a picture that says what it is, and CatPass points are "pass stars" with the PassStar
-- picture. Read by shared/PawLess. Off by default; go-live line docs/growth/go-live/pawLess.md.
return { default = "off" }
