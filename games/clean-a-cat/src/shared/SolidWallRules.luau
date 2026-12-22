--!strict
-- SolidWallRules (switch solidWalls, issue 2833; Derek 2026-12-10: "make the walls around spa one solid color"). The
-- spa plot's own walls mix colours: pink front walls and bands, cream side walls, a mint and dark mint wainscot and
-- outside bands. With the switch on, every wall is one colour all round, inside and out, on every plot:
--   * the shell walls (`_Wall`) and every panel flat on them (wainscot, pilasters, corner posts, parapet) take WALL;
--   * the thin strips on them (skirting, rails, crown band, cornice: ThemeOutsideRules.isStrip) take STRIP, a cream
--     a shade lighter, so a rail still shows as a line and never as a second colour.
-- The window trim, signs, lamps and art keep their colours. A worn wall look (ThemeOutsideRules, ThemeInsideRules)
-- dresses over the solid walls and gives the solid colours back when it comes off. Pure: boxes are in the plot's
-- pivot frame. Server (server/Util/SpaPlain.luau, called by PassWearService).
local ThemeInsideRules = require(script.Parent:WaitForChild("ThemeInsideRules"))
local ThemeOutsideRules = require(script.Parent:WaitForChild("ThemeOutsideRules"))

local SolidWallRules = {}

SolidWallRules.FLAG = "solidWalls"
SolidWallRules.WALL = Color3.fromRGB(255, 246, 236) -- the plot's own side wall cream
SolidWallRules.STRIP = Color3.fromRGB(255, 249, 242) -- the plot's own trim cream
SolidWallRules.PALETTE = table.freeze({
	front = SolidWallRules.WALL,
	sides = SolidWallRules.WALL,
	accent = SolidWallRules.STRIP,
}) :: ThemeOutsideRules.Palette

-- The plot models it paints, by name ending: the shell, then the pieces flat on it inside and out.
SolidWallRules.WALLS = "_Wall"
SolidWallRules.PAINTED = table.freeze({
	"_Bands",
	"_Shell_Decor",
	"_Facade_Decor",
	"_Show_Tier3_Outside_Decor",
}) :: { string }

-- (switch wallFill, issue 3665) The wall piece that closed the old VIP doorway: StationService's name for it in the
-- plot's Stations folder. Its wall took the plot walls' colour, its wainscot was painted as the plot's (fillPaint).
-- Since issue 3962 that doorway is wall in the plot models and the piece is no longer drawn, so nothing carries this
-- name; this and SpaFill go with issue 3970.
SolidWallRules.FILL_FLAG = "wallFill"
SolidWallRules.FILL = "VipDoorFill"

-- (wallFill) The colour a piece of the fill (`box`, in the plot's pivot frame) takes: the plot wainscot's colours for
-- a piece flat on the room's inner wall, nil for one that is not (its hotel side, its pink outside band) or with no
-- closed room.
function SolidWallRules.fillPaint(box: ThemeOutsideRules.Box, room: ThemeOutsideRules.Box?): Color3?
	if room == nil then
		return nil
	end
	return ThemeInsideRules.paintWith(box, room, SolidWallRules.WALL, SolidWallRules.STRIP)
end

-- The colour the plot piece `box` takes, or nil to keep its own. `tail` is its model's name ending, `shell` the box
-- round the shell walls, `room` the room inside them (nil for a plot with no closed room).
function SolidWallRules.paint(
	tail: string,
	box: ThemeOutsideRules.Box,
	shell: ThemeOutsideRules.Box,
	room: ThemeOutsideRules.Box?
): Color3?
	if tail == SolidWallRules.WALLS then
		return SolidWallRules.WALL
	end
	local outside = ThemeOutsideRules.paint(box, shell, SolidWallRules.PALETTE)
	if outside ~= nil then
		return outside
	end
	if room == nil then
		return nil
	end
	return ThemeInsideRules.paintWith(box, room, SolidWallRules.WALL, SolidWallRules.STRIP)
end

return SolidWallRules
