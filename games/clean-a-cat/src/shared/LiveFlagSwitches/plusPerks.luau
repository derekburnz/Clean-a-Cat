--!strict
-- plusPerks (issue 2531): the Roblox Plus perks card. A small round "+" in the top bar (HUD/SideButtons) opens
-- UI/PlusCard: what Plus members get here, each with its picture, and "Get Roblox Plus", which asks PlusService to open
-- Roblox's own Plus prompt (RequestPlusPrompt). Members (Player.HasRobloxSubscription, read by PlusService) get +10%
-- coins on every hand wash (SpaService, its own recap line) and a gold + before their name in chat
-- (ThankYouController). Numbers in PlusRules. The card never opens by itself. Go-live line:
-- docs/growth/go-live/plusPerks.md.
return { default = "off" }
