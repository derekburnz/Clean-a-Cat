--!strict
-- offerBeside (issue 4579, Derek 2026-12-25: "Move where the starter cat shows to just be to the left of the 2 times
-- money. Where it is in the space where players put their thumbs to move the camera. Same with moving the pop-up before
-- it to join the group"): on a touch screen the Starter Pack button and the Join group tile stand just left of the 2x
-- money button at the top right (left of the coins when no 2x button shows), out from under the goal card. Read through
-- OfferBesideRules by HUD/OfferStack, HUD/GroupTile, HUD/SideButtons, HUD/StarterAd and HUD/BellPill. Needs boostBeside,
-- hudQuick, starterTile and, on a phone, phoneMenu. Client only; no price, purchase or save change.
-- Go-live line: docs/growth/go-live/offerBeside.md.
return { default = "off" }
