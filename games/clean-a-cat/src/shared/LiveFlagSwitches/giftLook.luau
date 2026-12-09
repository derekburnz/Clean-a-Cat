--!strict
-- giftLook (issue 2317, Derek 2026-12-08: the play gifts menu "kind of sucks"; fewer bubbles, pictures and words that
-- float): the Play gifts window in the look of Derek's Cat Cafe gift card. A dark band at the top shows the next gift
-- big with its picture, what it is and either its countdown or a big Claim; under it the five gifts float on a track
-- that fills toward the next one, with no tile behind each. Read by UI/PlayGiftLadder (drawn by UI/PlayGiftCard,
-- rules in shared/PlayGiftViewRules). Client only, no remote or save field. Go-live line: docs/growth/go-live/giftLook.md.
return { default = "off" }
