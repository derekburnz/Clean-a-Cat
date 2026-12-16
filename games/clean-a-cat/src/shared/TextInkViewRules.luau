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
--   TextInkViewRules.drawn(textSize, textScale, min, max)
--                                                 how tall fixed-size words are drawn, in design px, with the switch
--                                                 textSizeFit (issues 2980, 2982): TextSize grown by the player's own
--                                                 Roblox text size (Comfort.textScale), then held between a
--                                                 UITextSizeConstraint's MinTextSize and MaxTextSize (Kit.minText's
--                                                 floor of 19 draws a caption of TextSize 15 at 19: its outline was
--                                                 0.2 of 15, letter holes open on TV and laptop captions)
--   TextInkViewRules.closes(thickness, size)      whether an outline closes every hole at that size (the UI gate)
--   TextInkViewRules.luminance(r, g, b)           a colour's light (0 to 1, sRGB channels 0 to 1), as the UI gate reads it
--   TextInkViewRules.hidesHoles(words, box)       whether a box's colour (luminance) is so near the words' that their
--                                                 holes vanish into it (white words on a cream pill: a 9 reads as a
--                                                 blob, Derek 2026-12-09): such words get the rule like words over the world
--   TextInkViewRules.PLUG_FLAG                    the switch inkPlugs (issue 2715)
--   TextInkViewRules.plugs(thickness, size)       whether an outline of `thickness` on words `size` tall folds inside
--                                                 their holes, and if so the outline `edge` and nudge `reach` of the
--                                                 two plugs that fill them (UI/TextInkPlugs.luau)
--   TextInkViewRules.plugText(text, hex)          rich text with every font colour set to the outline's, for a plug
--
-- Why plugs (issue 2715, Derek 2026-12-10: "the inside of letters don't show the proper thickness of lettering
-- bordering ... across my entire game"): Roblox draws a word's outline (UIStroke) by tracing each letter's edge both
-- ways. Inside a hole thinner than twice the outline, the inner trace folds over itself and Roblox leaves the middle of
-- the hole bare: a light dot in a thin ring, and a thicker outline makes the dot bigger, not smaller. Checked offline
-- with the same outline maths (FreeType's stroker) on Fredoka One: the holes of e and A fold from 0.041 of the text
-- size, 8 from 0.055, 9 and 6 from 0.065, o from 0.097, O from 0.185, so TextInk's 0.2 folds every hole and the windows'
-- own 2 to 5 px outlines fold the small ones. A plug is a copy of the words in the outline colour with a thin outline
-- `edge` of its own (at most half the outline), nudged `reach` = thickness - edge, one left and one right, under a
-- copy of the words: together they cover every point within the outline's thickness of a letter,
-- which is what the outline should have drawn, so each hole is ink all the way through, or a clean ring where the hole
-- is wider than the outline. Measured at text sizes 10 to 80 and outlines 1 px to 0.25 of the size on every letter,
-- digit and & % @ #: no bare pixel left in any hole, and the outline outside the letters unchanged (a pixel's shading).
local TextInkViewRules = {}

TextInkViewRules.FLAG = "textInk"
TextInkViewRules.SHARE = 0.2 -- of the text size
-- a box at most this see-through is solid: words on it show its colour through their holes, so TextInk leaves them
TextInkViewRules.SOLID = 0.5
-- a box under this contrast with its words (WCAG ratio) shows no hole: white on cream is 1.1, on yellow 1.4, on the
-- green or blue buttons 2 and more (those keep their window's calm outline, decision 1859)
TextInkViewRules.PALE = 1.5
TextInkViewRules.LEAST = 2 -- design px: the thinnest outline, so small words keep an edge on a busy picture

TextInkViewRules.PLUG_FLAG = "inkPlugs"
-- an outline thicker than this share of the text size folds inside the thinnest holes (e and A, 0.041)
TextInkViewRules.FOLD = 0.04
TextInkViewRules.PLUG_EDGE = 0.05 -- of the text size: a plug's own outline, at most half the word's outline

-- (inkCover, issue 3297; Derek on a phone 2026-12-16: "the text overlapping still there", "the I that has two dots")
-- The words' own letters are drawn by Roblox under the plugs and the face, and on a device they are not always where
-- the copies are: a second set of light letters shows a few px above or under the face. The side plugs do not cover
-- them (they are nudged away from the letters on purpose). A cover is one more copy in the outline's colour, not
-- nudged, with an outline of COVER_SHARE of the words' outline: it hides the words' own letters wherever they sit
-- within that distance of the copies, and stays inside the words' outline while they are within the rest of it.
TextInkViewRules.COVER_FLAG = "inkCover"
TextInkViewRules.COVER_SHARE = 0.75

-- The cover's own outline for words with an outline of `thickness`: at least 1 px, always thinner than the outline.
function TextInkViewRules.cover(thickness: number): number
	return math.max(
		1,
		math.min(math.floor(thickness * TextInkViewRules.COVER_SHARE), thickness - 1)
	)
end

function TextInkViewRules.plugs(thickness: number, size: number): (boolean, number, number)
	if thickness < 2 or size <= 0 or thickness <= size * TextInkViewRules.FOLD then
		return false, 0, 0
	end
	local edge = math.max(
		1,
		math.min(math.floor(size * TextInkViewRules.PLUG_EDGE + 0.5), math.floor(thickness / 2))
	)
	return true, edge, thickness - edge
end

-- A plug draws every letter in the outline colour, so a coloured run in rich text (a struck old price) is the outline's
-- colour there too: a plug nudged out from under the words would otherwise show that colour at the outline's edge.
function TextInkViewRules.plugText(text: string, hex: string): string
	local out = string.gsub(
		text,
		"(<[Ff][Oo][Nn][Tt][^>]-[Cc][Oo][Ll][Oo][Rr]%s*=%s*)([\"'])[^\"']*%2",
		"%1%2#" .. hex .. "%2"
	)
	return out
end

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

function TextInkViewRules.drawn(
	textSize: number,
	textScale: number?,
	min: number?,
	max: number?
): number
	local size = textSize * math.max(textScale or 1, 0.01)
	if max ~= nil and max > 0 then
		size = math.min(size, math.max(max, min or 0))
	end
	if min ~= nil then
		size = math.max(size, min)
	end
	return size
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
