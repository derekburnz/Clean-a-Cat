--!strict
-- awaySeen (issue 4448): the "+1,240 while away" line's 10 seconds and its "until the first tap" start once the loading
-- screen and Roblox's video ad are gone. Without it they ran behind the loading screen, and pressing its Skip ended
-- the line before the player saw it. Read by HudController (AwayRules.holds).
return { default = "off" }
