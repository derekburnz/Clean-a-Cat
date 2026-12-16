--!strict
-- DeviceWordsRules (switch deviceWords, issue 3265). Derek, 2026-12-16: "should be easily playable with button guides
-- based on what device they are using". The guide lines were written for a phone: "Tap to close", "Tap to finish",
-- "Tap again", "Tap the camera", "Drag the bow onto the cat". A controller has nothing to tap and a mouse clicks.
--
-- With the switch on a line names the player's own device:
--   * touch keeps its words;
--   * a mouse reads Click for Tap (it drags as a finger does, so Drag stays);
--   * a controller reads Press for Tap and Move for Drag (the wash hand is moved with the stick, issue 3262).
-- Whole words only ("Tapped" and "Dragon" stay), and a word keeps its capital. Pure, so
-- tests/specs/DeviceWordsRules.spec.luau covers it; client/UI/DeviceWords asks it for every line it draws.
local DeviceWordsRules = {}

DeviceWordsRules.FLAG = "deviceWords"

-- UserInputService.PreferredInput's names.
DeviceWordsRules.TOUCH = "Touch"
DeviceWordsRules.MOUSE = "KeyboardAndMouse"
DeviceWordsRules.GAMEPAD = "Gamepad"
DeviceWordsRules.INPUTS =
	table.freeze({ DeviceWordsRules.TOUCH, DeviceWordsRules.MOUSE, DeviceWordsRules.GAMEPAD })

-- The words each device swaps, by the whole word as written.
local MOUSE_SWAPS = table.freeze({
	Tap = "Click",
	tap = "click",
	TAP = "CLICK",
}) :: { [string]: string }
local GAMEPAD_SWAPS = table.freeze({
	Tap = "Press",
	tap = "press",
	TAP = "PRESS",
	Drag = "Move",
	drag = "move",
	DRAG = "MOVE",
}) :: { [string]: string }
local SWAPS: { [string]: { [string]: string } } = {
	[DeviceWordsRules.MOUSE] = MOUSE_SWAPS,
	[DeviceWordsRules.GAMEPAD] = GAMEPAD_SWAPS,
}

-- `text` as it reads on `input` (a PreferredInput name). Touch, an unknown input and a line with none of the words
-- come back unchanged.
function DeviceWordsRules.now(text: string, input: string): string
	local swaps = SWAPS[input]
	if swaps == nil then
		return text
	end
	-- a run of letters is one word, so "Tapped" is never read as "Tap"; a word not in the table stays
	return (string.gsub(text, "%a+", swaps))
end

return DeviceWordsRules
