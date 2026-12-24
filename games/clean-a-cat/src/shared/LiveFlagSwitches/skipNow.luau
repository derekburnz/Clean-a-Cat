--!strict
-- skipNow (issue 4178; Derek 2026-12-23: "IF SKIPPING loading screen at start nothing loads even if a player skips
-- the ui especially and spa part of the game should pretty much instantly load"): the loading screen's Skip also ends
-- the wait the screen was covering. The HUD's buttons show at once instead of staying hidden until their pictures are
-- in (up to 10 s from the client's start; a late picture shows its stand-in until it lands: UI/LoadingScreen,
-- HUD/PictureReady.skip). And on every join the big preload of menu pictures takes its turn after the world, so the
-- spa's own meshes and textures are not fetched behind it (UI/Preload, shared/PreloadRules.worldHad). Client only,
-- nothing saved.
return { default = "off" }
