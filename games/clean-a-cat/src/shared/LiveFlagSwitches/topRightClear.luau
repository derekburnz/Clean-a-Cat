--!strict
-- topRightClear (issue 2533, Derek 2026-12-09): with hudQuick on, the coin pill stays clear under Roblox's top bar row
-- (the Quests, Daily and gear icons sat on its top edge on a 1920 x 1080 screen), and with hudPolish the friend chip
-- ("+10%") is a white chip tucked under the coin pill's left end. Read by client/UI/HUD/init.luau. Client only.
return { default = "off" }
