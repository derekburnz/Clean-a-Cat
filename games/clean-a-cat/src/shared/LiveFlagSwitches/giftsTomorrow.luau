--!strict
-- giftsTomorrow (issue 3375, Derek 2026-12-16: "for play gifts don't show just a tomorrow with checkmark, make the
-- rewards section be grayed out with come back tomorrow text over it clearly"): once every Play gift of today is taken,
-- the grid of gift cards is dimmed grey with a clear "Come back tomorrow" panel (a moon picture and the words) over it.
-- Needs giftBoard. Read by UI/PlayGiftBoard through shared/PlayGiftBoardRules.comeBack. Client only, no remote or
-- save field. Go-live line: docs/growth/go-live/giftsTomorrow.md.
return { default = "off" }
