--!strict
-- songSkip: a song Roblox will not load gives way to the next one (issue 4515, client/Audio). Without it that song never
-- ends, so the music stays silent until the player walks to another zone.
return { default = "off" }
