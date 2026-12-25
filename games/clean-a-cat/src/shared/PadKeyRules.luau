--!strict
-- PadKeyRules: the letter a gamepad button wears when its picture cannot be drawn (UI/PadKey, issue 3262). The
-- picture itself is Roblox's own for the player's controller (UserInputService:GetImageForKeyCode), so an Xbox pad
-- shows A and a PlayStation pad its cross; this is only the fallback under it, and what the UI gate sees. Pure, so
-- tests/specs/PadKeyRules.spec.luau covers it.
--
--   PadKeyRules.family(probe) -> "ps" | "xbox"   `probe` is UserInputService:GetStringForKeyCode(ButtonA): Roblox
--       answers "ButtonCross" on a PlayStation pad and "ButtonA" elsewhere
--   PadKeyRules.letter(key, family) -> string    the letter for the KeyCode named `key`; "" for a key with none
--   PadKeyRules.wide(letter) -> boolean          two letters or more: the disc is drawn as a short pill
--   PadKeyRules.width(letter) -> number          the disc's width in heights: a word ("View") needs a longer pill
local PadKeyRules = {}

export type Family = "ps" | "xbox"

local XBOX: { [string]: string } = {
	ButtonA = "A",
	ButtonB = "B",
	ButtonX = "X",
	ButtonY = "Y",
	ButtonL1 = "LB",
	ButtonR1 = "RB",
	ButtonL2 = "LT",
	ButtonR2 = "RT",
	Thumbstick1 = "L",
	Thumbstick2 = "R",
	ButtonSelect = "View",
	ButtonStart = "Menu",
	DPadLeft = "<",
	DPadRight = ">",
}

-- a PlayStation pad's face buttons are shapes; the fallback letters stay plain so every font draws them
local PS: { [string]: string } = {
	ButtonA = "X",
	ButtonB = "O",
	ButtonX = "Sq",
	ButtonY = "Tri",
	ButtonL1 = "L1",
	ButtonR1 = "R1",
	ButtonL2 = "L2",
	ButtonR2 = "R2",
	Thumbstick1 = "L",
	Thumbstick2 = "R",
	ButtonSelect = "Share",
	ButtonStart = "Opt",
	DPadLeft = "<",
	DPadRight = ">",
}

function PadKeyRules.family(probe: string?): Family
	return if probe == "ButtonCross" then "ps" else "xbox"
end

function PadKeyRules.letter(key: string, family: Family): string
	local list = if family == "ps" then PS else XBOX
	return list[key] or ""
end

function PadKeyRules.wide(letter: string): boolean
	return #letter >= 2
end

-- a longer word needs a longer pill: at the smallest text size "View" was 1 px wider than a two letter pill
function PadKeyRules.width(letter: string): number
	local count = #letter
	if count < 2 then
		return 1
	end
	return 1.5 + 0.35 * (count - 2)
end

return PadKeyRules
