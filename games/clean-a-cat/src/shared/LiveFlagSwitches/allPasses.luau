--!strict
-- allPasses: Every Pass (issue 2475; AllPassesRules, PassService): opens the sale of one game pass that counts as
-- every pass made here, now and later. The server refuses it when it saves the player nothing. Off: no sale; a player
-- who owns it keeps every pass (only the passes switch takes passes away).
return { default = "off" }
