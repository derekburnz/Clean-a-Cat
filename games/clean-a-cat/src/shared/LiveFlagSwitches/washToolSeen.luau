--!strict
-- washToolSeen (issue 2814; the store page video reshoot, 2026-12-10): the player's wash tool (Spa/ToolOnCat: sponge,
-- brush, shower, clipper) shows in the wash view for the whole wash. Before, WashScreenController's washSeal pass
-- hid its copy (a loose Workspace model) the first frame it stood more than WashScreenRules.KEEP studs from the tub
-- and kept it hidden. ToolOnCat marks its copy (WashScreenRules.OWN_ATTRIBUTE) and the wash screen never hides a
-- marked model. Client only, nothing sent or saved. First session: ships off.
return { default = "off" }
