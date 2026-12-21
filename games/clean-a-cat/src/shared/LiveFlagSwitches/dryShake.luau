--!strict
-- dryShake: (issue 3736) when the player's blow dry fills its bar the cat shakes his dry fur out with a sparkle while
-- the bar stays full (ScrubController shakeOff, as the other steps' full bars), then the bows come, so the dry runs
-- into the bow step. Read by Controllers/ScrubController (dryDone). Client only, cosmetic.
return { default = "off" }
