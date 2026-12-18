--!strict
-- saveWait (issue 3547; Derek, 2026-12-17: "fix no loading screen on join while save loads"): the quick loading screen
-- (switch loadingScreen, issue 2719) shows from the join, before the save is known, and holds under 100 until the save
-- is in (at most LoadingScreenRules.SAVE_MAX_SECONDS). A later join then ends as before; a first join fades at once so
-- the tutorial is not held. Off: the screen waits for the save and shows only on a later join known within SHOW_BY.
-- Read once as the screen starts (UI/LoadingScreen, shared/LoadingScreenRules.SAVE_FLAG). Client only; needs
-- loadingScreen on to be seen.
return { default = "off" }
