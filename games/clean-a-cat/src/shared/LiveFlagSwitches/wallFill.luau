--!strict
-- wallFill (issue 3665; Derek 2026-12-20: "back of store still shows a little bit of the wall miss designed and not
-- smooth all across like cat hotel colors sneaking in"): the wall piece that closes the old VIP doorway
-- (CleanACat_Area_VipDoorFill, drawn by StationService in the plot's Stations folder) takes the wall's colours like
-- the plot's own walls: solid walls paint its wainscot (server/Util/SpaPlain.luau), a worn wall look skins its face
-- and paints its wainscot (server/Util/SpaInside.luau). Its hotel side and its paw picture keep their colours. Server.
return { default = "off" }
