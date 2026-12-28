--!strict
-- groupGiftClear (issue 4981, found in the Studio look of issue 4748): a new player's FREE group gift waits until the lit
-- Helpers button of the first Hire Jo quest has gone for good (Helpers opened, or Jo hired), and on phones and tablets
-- it is smaller and stands above the goal card beside the coins, off the front customer's heart bar as seen from the
-- tub. Needs groupGift; the wait needs hireSpot and starterTwenty (without that one the Starter Pack would fill the spot
-- meanwhile). Client only: GroupAskController, HUD/GroupGiftTile, GroupGiftRules. No price and no save change.
-- Go-live line: docs/growth/go-live/groupGiftClear.md.
return { default = "off" }
