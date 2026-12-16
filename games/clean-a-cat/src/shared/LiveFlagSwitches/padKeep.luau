--!strict
-- padKeep: (issue 3294, from the controller run through 3259) a gamepad's selection never dies while a window is
-- open: a button destroyed, hidden or refused as the window redraws (Shop tabs, the Cats grid, Hire, Crate odds)
-- gives the selection back to the window's first button at once, and scroll lists are not stops of their own
-- (UI/GamepadNav); the recap card selects Next cat as it shows and lets go as it hides (UI/init, UI/Recap); B on
-- Profile goes back to Settings (WindowBackRules.SWITCHED). Needs gamepadNav. Client only. Its go-live line is
-- docs/growth/go-live/padKeep.md.
return { default = "off" }
