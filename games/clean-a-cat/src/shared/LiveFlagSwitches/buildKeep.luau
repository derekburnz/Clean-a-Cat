--!strict
-- buildKeep (issue 4286, from the build caps of issue 4273; Derek 2026-12-16: "lots of the menus seem to get more laggy
-- overtime so look into that"): every open of the Build window destroyed its drawing and built about 750 pieces again,
-- and so did a coin count that changed one Build button. With it on, the tabs, the Spa Level's bar or card and each row
-- stay between opens and redraws, and only the ones whose look changed are built again (BuildKeepRules). Client only,
-- read by UI/BuildKeep for UI/BuildWindow. Never changes what is shown.
return { default = "off" }
