--!strict
-- toolLevels: Tool levels (issue 2915): the Tools board and Build window sell level 2 and 3 of the Sponge, Brush,
-- Shower and Nail Clipper, each about 15% quicker at its step (ToolRules, ToolService, ScrubController, SpaService
-- brush strokes); Bubble Soap and the Pro Brush are level 2; the goal "Wash 5 cats" on PATH becomes "Upgrade the
-- Brush" (GuideRules.LEVEL_SWAPS). Sets Player attributes ToolLevel_<kind> for the tool looks (issue 2916)
return { default = "off" }
