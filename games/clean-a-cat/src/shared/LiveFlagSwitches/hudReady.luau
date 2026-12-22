--!strict
-- hudReady (issue 3872, Derek 2026-12-22: "for some reason my ui buttons was empty and is slowly loading in... this
-- should never happen"): the HUD's own pictures load first and alone, the loading screen stays up until they are in,
-- and the menu buttons wait for them, so a button never shows without its picture. After PreloadRules.HUD_HOLD seconds
-- the buttons show anyway, with a drawn stand-in for any picture still on its way. Read by UI/HUD/PictureReady,
-- UI/Preload, UI/LoadingScreen and UI/HUD/SideButtons. Client only. Needs hudQuick. Never on live without Derek's word.
return { default = "off" }
