--!strict
-- giftBoard (issue 2710, Derek 2026-12-09: the timed rewards window "is not structured or menu updated properly"):
-- the Play gifts window as a board of gift cards, after the Tip Jar in Derek's Catch a Cat Cafe. A strip on top with
-- the time played today, a bar to the next gift with its picture and countdown, and Claim all while two or more wait;
-- under it a grid of cards (five to a row) with each gift's minutes, picture, what it gives and one state: countdown,
-- green Claim, gold Ready or a tick. Parts are made once and only change their properties each second. Comes ahead
-- of giftLook. Read by UI/PlayGiftLadder (drawn by UI/PlayGiftBoard, rules in shared/PlayGiftBoardRules). Client
-- only, no remote or save field. Go-live line: docs/growth/go-live/giftBoard.md.
return { default = "off" }
