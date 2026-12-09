--!strict
-- topSupporters: the Top Supporters board on Bubble Square (issue 2351): the server counts Robux spent from Roblox
-- receipts and in-game pass buys into save.supporter and an OrderedDataStore, and SupporterService stands a board that
-- SupporterBoardController draws (names and places only, a face button to hide). Off: nothing is counted, written or
-- shown, and a stored total is left for when it is on again. Read by SupporterService, PurchaseService, PassService
-- and SupporterBoardController.
return { default = "off" }
