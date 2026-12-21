--!strict
-- youFace: (issue 3793, Derek 2026-12-21) the Pets window's You row circle shows the player's own Roblox avatar headshot
-- (rbxthumb AvatarHeadShot) in place of the paw; a player with no real user id (a test) keeps the paw. Read by
-- UI/PetsWindow. Off by default
return { default = "off" }
