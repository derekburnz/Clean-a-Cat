--!strict
-- rowFinish: a ready build's own row in the Build window has a green Finish button, and the HUD's Tap to finish pill
-- points with the yellow arrow picture and a tick picture in place of the paw and the text tick (issue 3355, Derek
-- 2026-12-16). Read by UI/BuildWindow and UI/HUD/BuildTracker; the row's press goes the pill's way (UI.onBuildTrack).
return { default = "off" }
