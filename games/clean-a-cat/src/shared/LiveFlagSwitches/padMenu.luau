--!strict
-- padMenu: (issue 3264, from the controller run through 3259) on a gamepad a small guide under the quick menu shows
-- the select button's picture, as the player's own controller draws it, with the word "Menu"; that button puts the
-- gold ring on the menu's first button (Shop), never a Robux offer, and a second press lets go. Hidden under a
-- window, during a wash and once a button is selected. Read by UI/PadMenu (started from UI/GamepadNav). Client only.
-- Its go-live line is docs/growth/go-live/padMenu.md.
return { default = "off" }
