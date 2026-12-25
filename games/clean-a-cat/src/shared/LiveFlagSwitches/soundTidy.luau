--!strict
-- soundTidy (issue 4394): another player's helper no longer dings all over town, the music waits for the player's saved
-- settings (a muted player stays muted on a join), the Sounds slider covers Roblox's own footsteps, jump and landing,
-- and the recap's Claim! clicks once. Read by src/client/Audio/SoundTidy.luau, AudioController and Effects/ClaimCoins.
return { default = "off" }
