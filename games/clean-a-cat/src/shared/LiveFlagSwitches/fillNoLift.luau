--!strict
-- fillNoLift: (routine upkeep, nightly UI gate TabRowStillGiftFirst at ipadminidev) UI/Window's room check counts what a
-- tab's card holds without the fill it drew for its group's frame (tabFill, roomFill). A fill drawn before the tab's
-- list grew stayed under it for one pass, the card read as taller than the room and was raised for good: Free cat
-- first, then Play gifts, moved the Rewards tab row 96 px on an iPad mini. Client only; off by default
return { default = "off" }
