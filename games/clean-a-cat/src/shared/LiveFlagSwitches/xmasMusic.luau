--!strict
-- xmasMusic: (issue 2513) outside every spa, soft Christmas songs play (four public domain carols in new
-- arrangements: Jingle Bells, Deck the Halls, We Wish You a Merry Christmas, Silent Night), shuffled so each new song
-- differs from the last; stepping into a spa crossfades back to the spa songs, which shuffle too. The player's own
-- Music setting still rules. Until the four songs have upload ids the outdoor list falls back to the spa songs.
-- Client only (Audio/MusicZone, Audio/Playlist, Audio/init.luau); no remote or save field; off by default
return { default = "off" }
