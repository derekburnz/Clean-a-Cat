--!strict
-- xmasSpaMusic: (issue 2891) inside the spas, two soft carols already in the game (Silent Night, We Wish You a Merry
-- Christmas) join the two spa songs for the holidays, only inside the Winter Bells dates (ChristmasRules.START to
-- FINISH), so the spa music is a little Christmas and goes back by itself after Jan 4. The player's own Music setting
-- still rules. Client only (Audio/SpaXmas, Audio/Playlist, Audio/init.luau); no remote or save field; off by default
return { default = "off" }
