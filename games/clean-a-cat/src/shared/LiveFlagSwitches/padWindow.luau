--!strict
-- padWindow: (issue 3263, from the controller run through 3259) on a gamepad every window's X wears the picture of
-- B, the button that closes it (needs gamepadNav), and a window with tabs shows the two bumpers' pictures at the
-- ends of its tab row (windowTabRow) and the bumpers step through the tabs. The pictures are the player's own
-- controller's (UI/PadKey). Read by UI/Window, UI/WindowTabs and UI/GamepadNav. Client only. Its go-live line is
-- docs/growth/go-live/padWindow.md.
return { default = "off" }
