--!strict
-- introWait: (issue 5062) a brand new player's loading screen stays until the game has loaded, when the opening's
-- truck can drive (LoadWholeRules.FIRST_MOST seconds at most; Skip works at once), and "Walk to the box" and the
-- box_landed report come when the box is really down and the camera is back, not 5.1 s after the scene's start. Read
-- by UI/LoadingScreen and OpeningController. The loading screen's part needs loadingScreen and loadWhole; client only,
-- nothing saved.
return { default = "off" }
