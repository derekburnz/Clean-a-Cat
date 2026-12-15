--!strict
-- washUiFixes: (issue 3166, wash loop polish round 3) the recap card's X only closes it (Next cat still fetches the
-- front cat), a player's first 3 washes of a visit hint after 1.5 s whatever the save holds, and the "hold to clean"
-- hand stays hidden while the step's bar is moving (WashUiFixesRules; UI/Recap, RecapController, UI/HUD/ShowHow,
-- UI/HUD/PressHint). Off: as before.
return { default = "off" }
