--!strict
-- CameraLookRules: the pure rules behind camera mode's look rows (issue 2793, switch cameraLook). Derek asked for
-- settings that make footage look better; the store page video found the sky changes between sessions and between
-- the spa (day) and the town (night), so cuts did not match. While camera mode is on (UI/CameraMode), the player may
-- lock the time of day and set the camera's field of view. Nothing here is saved.
--
--   CameraLookRules.FLAG                 the switch key
--   CameraLookRules.TIMES                the Time of day options in order: "auto" (the game's own sky), then the locks
--   CameraLookRules.LOCKS                the locks Effects/Sky knows: day, dusk, night
--   CameraLookRules.WORDS, .ICONS        each option's word and picture (an Icons name)
--   CameraLookRules.time(value)          a known option, else "auto"
--   CameraLookRules.lock(time)           the Sky lock for an option (nil for auto)
--   CameraLookRules.FOV_MIN, FOV_MAX     degrees: the closest view (slider right) and the widest (slider left)
--   CameraLookRules.FOV_DEFAULT          Roblox's own 70, where the slider starts and what camera mode puts back
--   CameraLookRules.fov(level)           the field of view for a Zoom level 0..1: 0 the widest, 1 the closest, as a
--                                        zoom slider reads (more to the right is closer); bad input: the default
--   CameraLookRules.level(fov)           the Zoom level 0..1 for a field of view
local CameraLookRules = {}

CameraLookRules.FLAG = "cameraLook"

CameraLookRules.TIMES = table.freeze({ "auto", "day", "dusk", "night" })
CameraLookRules.LOCKS =
	table.freeze({ day = true, dusk = true, night = true } :: { [string]: boolean })
CameraLookRules.WORDS = table.freeze({
	auto = "Auto",
	day = "Day",
	dusk = "Dusk",
	night = "Night",
} :: { [string]: string })
CameraLookRules.ICONS = table.freeze({
	auto = "SkyAuto",
	day = "Sun",
	dusk = "Dusk",
	night = "Moon",
} :: { [string]: string })

CameraLookRules.FOV_MIN = 30
CameraLookRules.FOV_MAX = 100
CameraLookRules.FOV_DEFAULT = 70

function CameraLookRules.time(value: any): string
	if type(value) == "string" and CameraLookRules.WORDS[value] ~= nil then
		return value
	end
	return "auto"
end

function CameraLookRules.lock(time: string): string?
	return if CameraLookRules.LOCKS[time] then time else nil
end

function CameraLookRules.fov(level: any): number
	if type(level) ~= "number" or level ~= level then
		return CameraLookRules.FOV_DEFAULT
	end
	local t = math.clamp(level, 0, 1)
	local degrees = CameraLookRules.FOV_MAX
		- (CameraLookRules.FOV_MAX - CameraLookRules.FOV_MIN) * t
	return math.floor(degrees + 0.5)
end

function CameraLookRules.level(fov: number): number
	if fov ~= fov then
		return CameraLookRules.level(CameraLookRules.FOV_DEFAULT)
	end
	local t = (CameraLookRules.FOV_MAX - fov) / (CameraLookRules.FOV_MAX - CameraLookRules.FOV_MIN)
	return math.clamp(t, 0, 1)
end

return CameraLookRules
