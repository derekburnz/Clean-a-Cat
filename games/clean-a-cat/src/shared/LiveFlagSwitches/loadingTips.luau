--!strict
-- loadingTips (issue 3313; Derek, 2026-12-16: "can also have rotating tips / images of updates on the loading screen
-- while players wait(make sure they don't take time to load tho but are instantly there)"): one line under Skip on
-- the quick loading screen (switch loadingScreen, issue 2719) with a small picture and a short tip or one of the
-- newest updates ("New: ..."), a different one each join and every 3 seconds. The words and a drawn stand-in show on
-- the first frame; the real picture goes over it when Roblox has it and nothing waits for it. Read once as the screen
-- is built (UI/LoadingScreen, shared/LoadingTipRules). Client only; needs loadingScreen on to be seen.
return { default = "off" }
