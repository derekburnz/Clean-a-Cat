--!strict
-- resetAnyone (issue 3783, Derek 2026-12-21: "add a reset save button in settings to bottom right and make players
-- confirm it"): every player may reset their save, not only the owner on live (ResetRules.may, ResetService), and
-- Settings shows a Reset save row at the bottom right whose Reset opens a red confirm inside the window
-- (UI/Settings, UI/ResetConfirm): pictures of what goes (coins, cats, spa) and what stays (Robux buys), Keep playing,
-- and a red Reset that needs a second tap. Robux purchases stay owned (ResetRules.keep). Off by default.
return { default = "off" }
