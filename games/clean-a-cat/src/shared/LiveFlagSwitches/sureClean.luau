--!strict
-- sureClean (issue 3283, Derek 2026-12-16: "the green on green buttons for confirming things looks bad"): a price
-- tapped once in the Town Stall, the Event Booth (items and the Snow Crate) and the Snow Globe (rolls and shard
-- buys) turns into a green button with a white round badge holding a deep green tick and one short word ("Buy?",
-- "Roll?"), in place of the mint green tick picture on the green button. Read by UI/SureButton (SureButtonRules),
-- which StallCard, EventBoothWindow and GachaWindow call. Client only. Needs nothing; off, each window draws the
-- old tick picture.
return { default = "off" }
