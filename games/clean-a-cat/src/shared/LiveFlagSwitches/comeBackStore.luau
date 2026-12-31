--!strict
-- comeBackStore: (issue 5408) the wait for the daily come back message is one number for each player in an ordered
-- DataStore, no longer an entry in the game's shared memory (MemoryStore), which filled up so that Roblox refused every
-- message. What it says is worked out from the player's save when it is sent. What waits in the old queue is still sent.
-- Needs comeBackReal and comeBackNotify. ComeBackRules.stored, NotifyService. No save field, no remote change.
return { default = "off" }
