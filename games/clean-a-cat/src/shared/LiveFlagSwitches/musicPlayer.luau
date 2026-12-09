--!strict
-- musicPlayer: (issue 2514) a Songs row in the Settings card: Shuffle (on by default, green), the song list (its
-- picture is the song playing; a tap opens the list over the card, never by itself; a tap on a song plays it and
-- keeps it, shuffle off) and Skip (the next song). Turning shuffle back on goes back to random songs. The choice
-- lasts this visit only (no save field). Lists the Christmas songs too while xmasMusic is on. Client only
-- (UI/Settings, SettingsController, Audio); no remote; off by default
return { default = "off" }
