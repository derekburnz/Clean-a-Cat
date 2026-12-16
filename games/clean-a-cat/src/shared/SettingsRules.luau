--!strict
-- SettingsRules: the player's own settings on the Settings card (#230, switch settingsCard) and how a slider turns
-- a pointer into a level. Pure, so tests/specs/SettingsRules.spec.luau covers it. With the switch saveSettings on
-- (issue 2316) they are kept in the save field `settings` (SaveSchema): SettingsService sends them on join and saves
-- a change the client sends with RequestSaveSettings once the player stops (SAVE_QUIET); clean() reads the saved
-- field and parse() checks what a client sends.
local SettingsRules = {}

export type Settings = {
	music: number, -- 0..1, the Music slider
	sounds: number, -- 0..1, the Sounds slider
	lessShake: boolean, -- calmer cat motion and bursts (with Roblox's Reduced Motion, through UI/Comfort)
	lessSparkle: boolean, -- fewer flashes and particles (through UI/Comfort)
	hudSize: HudSize, -- (switch hudSize, issue 2216) how big the HUD's quick menu pictures are (through UI/HudSize)
	rareShouts: boolean, -- (rareShout, issue 2057) the banner when someone on any server gets a Legendary
	hints: boolean, -- (hintsToggle, issue 2777) the guide highlights, arrows and hands (through UI/Hints)
}

export type HudSize = "small" | "normal" | "large"

SettingsRules.DEFAULTS = table.freeze({
	music = 1,
	sounds = 1,
	lessShake = false,
	lessSparkle = false,
	hudSize = "normal" :: HudSize,
	rareShouts = true,
	hints = true,
}) :: Settings

-- (switch hudSize, issue 2216) the three HUD sizes, smallest first, and how much each scales the HUD's buttons.
-- A size never takes a picture under the 44 px tap: UI/HUD/SideButtons floors it (SettingsRules.quickSize).
local HUD_SIZES: { HudSize } = { "small", "normal", "large" }
SettingsRules.HUD_SIZES = table.freeze(HUD_SIZES)
SettingsRules.HUD_SCALE =
	table.freeze({ small = 0.85, normal = 1, large = 1.2 }) :: { [string]: number }
SettingsRules.MIN_TAP = 44 -- real px

-- One press of a slider with a gamepad moves it this far. It goes down from full to 0 and then back up a step at a
-- time, so a controller player never drops from full to silence in one press (Review-QA on #231).
SettingsRules.GAMEPAD_STEP = 0.25

-- (saveSettings, issue 2316) the keys a saved or sent settings table may hold, and how long the client waits after
-- the last change (a slider is still moving) before it sends the values to be saved. The server takes one a second.
SettingsRules.KEYS = table.freeze({
	"music",
	"sounds",
	"lessShake",
	"lessSparkle",
	"hudSize",
	"rareShouts",
	"hints",
}) :: { string }
SettingsRules.SAVE_QUIET = 1
local LEVEL_KEYS = { music = true, sounds = true }
local SWITCH_KEYS = { lessShake = true, lessSparkle = true, rareShouts = true, hints = true }

function SettingsRules.defaults(): Settings
	return table.clone(SettingsRules.DEFAULTS) :: Settings
end

-- (switch halfVolume, issue 2530, Derek 2026-12-09: "usually 100% is too loud") A player who has not moved the
-- Music or Sounds slider yet starts at START_LEVEL on both; a saved or moved level always wins.
SettingsRules.HALF_FLAG = "halfVolume"
SettingsRules.START_LEVEL = 0.5

-- The defaults a fresh player starts with: both sliders at START_LEVEL when `half`, else DEFAULTS.
function SettingsRules.startDefaults(half: boolean): Settings
	local out = SettingsRules.defaults()
	if half then
		out.music = SettingsRules.START_LEVEL
		out.sounds = SettingsRules.START_LEVEL
	end
	return out
end

-- A HUD size from anything; a missing or broken value is "normal".
function SettingsRules.hudSize(raw: unknown): HudSize
	if raw == "small" then
		return "small"
	elseif raw == "large" then
		return "large"
	end
	return "normal"
end

-- How much a HUD size scales the HUD's buttons.
function SettingsRules.hudScale(size: unknown): number
	return SettingsRules.HUD_SCALE[SettingsRules.hudSize(size)]
end

-- A quick menu picture's side in design px: `base` times the size, never under the 44 px tap once the screen's
-- `screenScale` applies.
function SettingsRules.quickSize(base: number, size: unknown, screenScale: number): number
	local wanted = math.floor(base * SettingsRules.hudScale(size) + 0.5)
	local floor = math.ceil(SettingsRules.MIN_TAP / math.max(screenScale, 0.01))
	return math.max(wanted, floor)
end

-- A slider level kept inside 0..1; a missing or broken value is the default.
function SettingsRules.level(raw: unknown, default: number): number
	if type(raw) ~= "number" or raw ~= raw then
		return default
	end
	return math.clamp(raw, 0, 1)
end

-- (saveSettings, issue 2316) A Settings from anything, such as the save's `settings` field: each known key of the
-- right kind is kept (levels clamped to 0..1, a HUD size not in HUD_SIZES is Normal), a missing or broken one takes
-- its default and unknown keys are dropped. Never fails, so an old or damaged save always loads.
function SettingsRules.clean(raw: unknown): Settings
	local out = SettingsRules.defaults()
	if type(raw) ~= "table" then
		return out
	end
	local data = raw :: { [any]: unknown }
	out.music = SettingsRules.level(data.music, out.music)
	out.sounds = SettingsRules.level(data.sounds, out.sounds)
	out.hudSize = SettingsRules.hudSize(data.hudSize)
	local lessShake, lessSparkle, rareShouts = data.lessShake, data.lessSparkle, data.rareShouts
	if type(lessShake) == "boolean" then
		out.lessShake = lessShake
	end
	if type(lessSparkle) == "boolean" then
		out.lessSparkle = lessSparkle
	end
	if type(rareShouts) == "boolean" then
		out.rareShouts = rareShouts
	end
	local hints = data.hints
	if type(hints) == "boolean" then
		out.hints = hints
	end
	return out
end

-- (saveSettings, issue 2316) What a client sends with RequestSaveSettings, checked strictly: a table holding every
-- key of KEYS and nothing else, levels finite numbers in 0..1, switches booleans and the HUD size one of HUD_SIZES.
-- Anything else is refused (nil), so a bad client value is never stored.
function SettingsRules.parse(raw: unknown): Settings?
	if type(raw) ~= "table" then
		return nil
	end
	local data = raw :: { [any]: unknown }
	local count = 0
	for key, value in data do
		count += 1
		if count > #SettingsRules.KEYS or type(key) ~= "string" then
			return nil
		end
		if LEVEL_KEYS[key] then
			if type(value) ~= "number" or value ~= value or value < 0 or value > 1 then
				return nil
			end
		elseif SWITCH_KEYS[key] then
			if type(value) ~= "boolean" then
				return nil
			end
		elseif key == "hudSize" then
			if SettingsRules.hudSize(value) ~= value then
				return nil
			end
		else
			return nil
		end
	end
	if count ~= #SettingsRules.KEYS then
		return nil
	end
	return SettingsRules.clean(data)
end

-- (saveSettings) Whether two settings hold the same values, so an unchanged one is not sent or saved again.
function SettingsRules.same(a: Settings, b: Settings): boolean
	local left, right = a :: any, b :: any
	for _, key in SettingsRules.KEYS do
		if left[key] ~= right[key] then
			return false
		end
	end
	return true
end

-- The level for a pointer at screen x on a slider whose track starts at `left` and is `width` wide, with a thumb
-- `thumb` wide that stays inside the track (the level is where the thumb's middle is).
function SettingsRules.fromPointer(x: number, left: number, width: number, thumb: number): number
	local travel = width - thumb
	if travel <= 0 then
		return 0
	end
	return math.clamp((x - left - thumb / 2) / travel, 0, 1)
end

-- Where the thumb's middle sits, from the track's left edge, for `level`.
function SettingsRules.thumbCentre(level: number, width: number, thumb: number): number
	return thumb / 2 + math.max(width - thumb, 0) * math.clamp(level, 0, 1)
end

-- The next level and direction for a gamepad press: one step in `direction` (1 up, -1 down), turning round at
-- either end, so the level walks 1, 0.75, 0.5, 0.25, 0, 0.25 and so on.
function SettingsRules.step(level: number, direction: number): (number, number)
	local stepSize = SettingsRules.GAMEPAD_STEP
	local dir = if direction < 0 then -1 else 1
	if dir > 0 and level >= 1 - 1e-6 then
		dir = -1
	elseif dir < 0 and level <= 1e-6 then
		dir = 1
	end
	local steps = level / stepSize
	local next = if dir > 0
		then (math.floor(steps + 1e-6) + 1) * stepSize
		else (math.ceil(steps - 1e-6) - 1) * stepSize
	return math.clamp(next, 0, 1), dir
end

-- (switch padGuides, issue 3295) A D-pad press left (direction -1) or right (+1) on a selected slider: one
-- PAD_NUDGE step that way from `level`, landing on the step grid, never past 0 or 1 (no wrap, unlike A's step).
SettingsRules.PAD_NUDGE = 0.1

function SettingsRules.nudge(level: number, direction: number): number
	local stepSize = SettingsRules.PAD_NUDGE
	local steps = level / stepSize
	local next = if direction < 0
		then (math.ceil(steps - 1e-6) - 1) * stepSize
		else (math.floor(steps + 1e-6) + 1) * stepSize
	return math.clamp(math.round(next / stepSize) * stepSize, 0, 1)
end

return SettingsRules
