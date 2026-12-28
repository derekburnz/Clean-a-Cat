--!strict
-- supporterAmounts: the Top Supporters board (issue 4712; Derek, 2026-12-25: "show an amount supported and make it
-- update without players needing to rejoin"; 2026-12-27: "just a cat icon shown for profile instead of the players
-- character"): every row and the You bar show the Robux total with Roblox's Robux sign, every face is the player's own
-- character by user id, and a purchase, a join or a hide moves the board for everyone in that server at once (other
-- servers with their next read, 2 minutes). A hidden player's id, name and total never leave the server. Off: names
-- and places only, and the board moves only when the store is read. Needs topSupporters and boardLook. Read by
-- SupporterService and SupporterBoardController.
return { default = "off" }
