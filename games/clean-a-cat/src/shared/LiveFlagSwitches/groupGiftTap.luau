--!strict
-- groupGiftTap (issue 4992, found in the Studio look of issue 4981): the red X of the FREE group gift takes its taps
-- beside the gift's picture, on every screen. Before, its tap area lay over the picture's right quarter on a phone, and
-- a tap there said no to the offer for good. Needs groupGift. Client only: HUD/GroupGiftTile.
-- No price and no save change.
-- Go-live line: docs/growth/go-live/groupGiftTap.md.
return { default = "off" }
