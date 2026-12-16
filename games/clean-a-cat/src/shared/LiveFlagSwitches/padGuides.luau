--!strict
-- padGuides: (issue 3295, from the controller run through 3259) the last controller guides: on a gamepad the Drop
-- pill shows Y's picture (UI/HUD/DropButton); the wash show-how finger hides while the gamepad's wash hand shows
-- (padWash, UI/HUD/ShowHow); in Settings the D-pad's left and right move the selected slider a tenth, with the two
-- arrows' pictures under its ends (UI/Settings, SettingsRules.nudge). Pictures from UI/PadKey. Client only. Its
-- go-live line is docs/growth/go-live/padGuides.md.
return { default = "off" }
