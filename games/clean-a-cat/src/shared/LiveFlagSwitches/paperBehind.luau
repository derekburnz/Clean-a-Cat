--!strict
-- paperBehind (issue 3745; Derek 2026-12-21: "the wallpapers look kinda buggy and not fully filled now" and "make sure
-- wall paper lines stay even with decor there just put it behind the decor instead of cutting it off"): the pattern
-- looks' wall pieces (WallPatternRules, read by server Util/SpaInside) pass behind the wall decor, wainscot,
-- pilasters, crown and beam brackets instead of being cut round them, so every stripe runs the wall's full height at
-- an even step. Only doors, windows and anything flush enough to z-fight still cut them. Server only. Looks only.
return { default = "off" }
