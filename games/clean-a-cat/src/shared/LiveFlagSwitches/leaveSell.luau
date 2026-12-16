--!strict
-- leaveSell: the big leave screen (issue 3299; needs pauseSummary, client only). While Roblox's own menu is open the
-- pause summary's cards, pill and chips make way for two big hooks: the next daily reward ("DAY 2 REWARD" with its
-- picture) and "EARNS OFFLINE +N an hour" (the helpers' real rate, or the window cats' one hour jar). Big cards beside
-- the menu on a computer or TV; on a phone, where Roblox's menu fills the screen, a banner in the top bar strip.
-- LeaveSellRules, UI/LeaveSell and LeaveLinesController read it.
return { default = "off" }
