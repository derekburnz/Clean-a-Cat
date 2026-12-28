--!strict
-- groupGiftPress (issue 5031, found in the Studio look of issue 4992): a press on the FREE group gift or its red X
-- squashes what is drawn and leaves the tap area its size. Before, the whole button shrank toward its corner, so a tap on
-- the gift's lowest pixels (about 8 px on an iPad, 4 px on a phone) ended outside it and did nothing. Needs groupGift.
-- Client only: UI/Motion (press), HUD/GroupGiftTile. No price and no save change.
-- Go-live line: docs/growth/go-live/groupGiftPress.md.
return { default = "off" }
