--!strict
-- BodyTextRules: how wide a line of the body font is (issue 1461). The body font is Nunito Bold (UI/Kit.BODY_FACE).
-- TextService:GetTextSize takes the heading font only and guesses wide of this one, so a window that asked it whether
-- a body line fits got the wrong answer on a phone: "+30% helper coins" was said to fit a pet tile and ended in "...".
-- These are the font's own advance widths, so the answer is the same on every device and in the UI gate, and it
-- never waits on the engine.
-- Pure numbers: ems are parts of the text size, so a line `ems` wide at text size 19 is ems * 19 px wide.
local BodyTextRules = {}

-- Ems for character codes 32 to 126: Nunito Bold, Google Fonts.
local ADVANCE = {
	0.271,
	0.248,
	0.448,
	0.6,
	0.6,
	0.945,
	0.726,
	0.243,
	0.358,
	0.358,
	0.453,
	0.6,
	0.248,
	0.434,
	0.248,
	0.313,
	0.6,
	0.6,
	0.6,
	0.6,
	0.6,
	0.6,
	0.6,
	0.6,
	0.6,
	0.6,
	0.248,
	0.248,
	0.6,
	0.6,
	0.6,
	0.459,
	0.95,
	0.744,
	0.688,
	0.68,
	0.762,
	0.597,
	0.562,
	0.736,
	0.773,
	0.282,
	0.354,
	0.665,
	0.562,
	0.868,
	0.748,
	0.785,
	0.652,
	0.785,
	0.686,
	0.631,
	0.621,
	0.738,
	0.713,
	1.113,
	0.672,
	0.618,
	0.605,
	0.354,
	0.313,
	0.354,
	0.6,
	0.5,
	0.377,
	0.547,
	0.6,
	0.472,
	0.6,
	0.542,
	0.364,
	0.604,
	0.585,
	0.255,
	0.259,
	0.536,
	0.319,
	0.877,
	0.585,
	0.576,
	0.6,
	0.6,
	0.392,
	0.488,
	0.384,
	0.579,
	0.527,
	0.853,
	0.546,
	0.526,
	0.474,
	0.391,
	0.288,
	0.391,
	0.6,
}
local OTHER = 0.6 -- a letter outside that range (an accent, a dot between words): the font's average
local WIDE = 1.15 -- an emoji or a symbol such as a star

BodyTextRules.SPARE = 1.03 -- room kept beside a line, as letters drawn at a part of a pixel round up

-- How wide `text` is on one line, in ems.
function BodyTextRules.ems(text: string): number
	local width = 0
	for _, code in utf8.codes(text) do
		if code >= 32 and code <= 126 then
			width += ADVANCE[code - 31]
		elseif code >= 0x2600 then
			width += WIDE
		else
			width += OTHER
		end
	end
	return width
end

-- How wide `text` is on one line at text size `size`, in the same px as `size`.
function BodyTextRules.width(text: string, size: number): number
	return BodyTextRules.ems(text) * size
end

-- True when `text` at `size` fits one line of a box `room` wide, with the room to spare.
function BodyTextRules.fits(text: string, size: number, room: number): boolean
	return BodyTextRules.width(text, size) * BodyTextRules.SPARE <= room
end

return BodyTextRules
