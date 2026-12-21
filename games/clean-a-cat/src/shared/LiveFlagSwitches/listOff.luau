--!strict
-- listOff: Roblox's own player list (the "Leaderboard" panel with People) is turned off for every player, so it never
-- opens over the top right buttons on join (issue 3746, Derek 2026-12-21). Roblox lets a game neither move that list
-- nor start it closed, only turn it off; the game has no leaderstats, so it only showed names, and Roblox's Esc menu
-- still lists the people in the server. Read by Controllers/PlayerListController. Off by default.
return { default = "off" }
