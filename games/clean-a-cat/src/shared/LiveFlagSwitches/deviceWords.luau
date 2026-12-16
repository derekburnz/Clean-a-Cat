--!strict
-- deviceWords (issue 3265; Derek 2026-12-16: "should be easily playable with button guides based on what device they
-- are using"): the guide lines name the player's own device. A line that says Tap ("Tap to close", "Tap to finish",
-- "Tap again", "Tap the camera", "Tap each claw") reads Press on a controller and Click with a mouse, and Drag reads
-- Move on a controller; touch keeps Tap and Drag. The line changes as the player changes device. Client only:
-- DeviceWordsRules, UI/DeviceWords and the places that draw the lines (UI/HUD, HUD/ShowHow,
-- HUD/BuildTracker, UI/RewardPop, UI/PetRoll, UI/HelperTubTab, UI/Settings, UI/PetsWindow, BuildWindowController).
-- Needs nothing. Off: every line reads as written.
return { default = "off" }
