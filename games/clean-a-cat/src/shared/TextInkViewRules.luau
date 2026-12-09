--!strict
-- TextInkViewRules: the one outline every outlined word in the UI gets, behind the switch textInk (issue 2313, Derek
-- 2026-12-08 on his phone: "if I have an 8 as the last number, the bottom half of the 8 is filled, but the top isn't
-- ... a lot of inconsistencies with UI text or things showing through"; his call of 2026-12-06: letter holes fixed
-- everywhere). Pure numbers; UI/TextInk.luau applies them to every text outline (a Contextual UIStroke).
--
-- Why a share of the text size: a word's ink outline closes a letter's hole (the inside of o, p, d, 8, 6, 9, 0, A,
-- B, U) only when it reaches past the hole's middle. Every window chose its own fixed thickness (2, 3 or 5 px) at
-- text sizes from 14 to 46, so the same outline closed the small loop of an 8 and not its big one at one size, and
-- both at another: half filled digits, and the world through an O. Measured on Fredoka: the middle of a digit's hole
-- is at most 0.085 of the text size from its edge, a lower case letter's 0.1, an O's 0.16 to 0.19. An outline of 0.2
-- of the text size closes every hole the UI gate draws (an outline reaching its whole thickness past the letter), and
-- every digit and lower case hole even if Roblox draws half of it inside the letter. It grows with the words, so a
-- big coin count and a small price look the same.
--
--   TextInkViewRules.FLAG                         the switch
--   TextInkViewRules.thickness(size)              the outline in design px for words drawn `size` design px tall
--   TextInkViewRules.size(textSize, scaled, boundsY, scale)
--                                                 how tall words are drawn, in design px: TextSize, or for TextScaled
--                                                 words their drawn height (TextBounds, in screen px) over the UIScale
--   TextInkViewRules.closes(thickness, size)      whether an outline closes every hole at that size (the UI gate)
--   TextInkViewRules.luminance(r, g, b)           a colour's light (0 to 1, sRGB channels 0 to 1), as the UI gate reads it
--   TextInkViewRules.hidesHoles(words, box)       whether a box's colour (luminance) is so near the words' that their
--                                                 holes vanish into it (white words on a cream pill: a 9 reads as a
--                                                 blob, Derek 2026-12-09): such words get the rule like words over the world
local TextInkViewRules = {}

TextInkViewRules.FLAG = "textInk"
TextInkViewRules.SHARE = 0.2 -- of the text size
-- a box at most this see-through is solid: words on it show its colour through their holes, so TextInk leaves them
TextInkViewRules.SOLID = 0.5
-- a box under this contrast with its words (WCAG ratio) shows no hole: white on cream is 1.1, on yellow 1.4, on the
-- green or blue buttons 2 and more (those keep their window's calm outline, decision 1859)
TextInkViewRules.PALE = 1.5
TextInkViewRules.LEAST = 2 -- design px: the thinnest outline, so small words keep an edge on a busy picture

function TextInkViewRules.thickness(size: number): number
	return math.max(TextInkViewRules.LEAST, math.ceil(size * TextInkViewRules.SHARE - 1e-6))
end

function TextInkViewRules.size(
	textSize: number,
	scaled: boolean,
	boundsY: number?,
	scale: number?
): number
	if scaled and boundsY and boundsY > 0 then
		return boundsY / math.max(scale or 1, 0.01)
	end
	return textSize
end

-- `slack` design px under the rule still counts (TextScaled words are measured, so a rounding apart is the same).
function TextInkViewRules.closes(thickness: number, size: number, slack: number?): boolean
	return thickness + (slack or 0) >= size * TextInkViewRules.SHARE - 1e-6
end

local function linear(c: number): number
	return if c <= 0.03928 then c / 12.92 else ((c + 0.055) / 1.055) ^ 2.4
end

function TextInkViewRules.luminance(r: number, g: number, b: number): number
	return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
end

function TextInkViewRules.hidesHoles(words: number, box: number): boolean
	local hi, lo = math.max(words, box), math.min(words, box)
	return (hi + 0.05) / (lo + 0.05) < TextInkViewRules.PALE
end

return TextInkViewRules
