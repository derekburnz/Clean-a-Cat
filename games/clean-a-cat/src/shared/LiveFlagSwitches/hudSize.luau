--!strict
-- hudSize: (with hudQuick; issue 2216) a HUD size row on the Settings card: three picture buttons (the Shop picture
-- small, middling and big) for Small, Normal and Large; the pick scales the quick menu's pictures, words and gaps
-- (0.85, 1, 1.2), never under the 44 px tap; kept on the device for the session like the other settings
-- (SettingsRules.hudSize, UI/HudSize, UI/Settings, UI/HUD/SideButtons); client only; off by default
return { default = "off" }
