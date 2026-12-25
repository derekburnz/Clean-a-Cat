--!strict
-- bigTextMenus: (issue 4386) with Roblox's text size on Large to Largest, a text that does not fit its box steps down
-- until it does, never under the size everyone else sees. Nothing runs at the normal text size. Read by UI/TextRoom.
-- Client only.
return { default = "off" }
