--!strict
-- notifySure (issue 4447): a player who leaves with a long build running and an expedition that ends first still gets
-- "your build is done" when the game has no text for the expedition message (the live game has none). Without it the
-- expedition message was picked, could not be sent, and nothing came. Read by NotifyService (NotifyRules.sendable).
return { default = "off" }
