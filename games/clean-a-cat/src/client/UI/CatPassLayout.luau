--!strict
-- CatPassLayout: the CatPass window's layout numbers (switch passLayout, issue 1983; Design-Agent's comment there:
-- "Window: row named Paid. 12 design px clear between the two rows. Picture centred in the top 60% of each card,
-- words in the bottom 40%. A reward with no picture yet shows its kind's picture."). UI/CatPassWindow reads these
-- while the switch is on; with it off the window is as it was. Layout only: the rewards, their order and the prices
-- are CatPassRules and Gameplay-Engineer's.
-- Pure, so tests/specs/CatPassLayout.spec.luau covers it.
--
--   CatPassLayout.rowSpacer(pad) -> number            design px of spacer between the rows, for a list padding `pad`
--   CatPassLayout.card(tileH, pic, words, share?) -> Card   where the picture and the words sit in a card `tileH` tall;
--                                                     `share` is the picture's top share (PIC_SHARE by default)
--   CatPassLayout.picture(icon, wearKind, crate, has) -> string   the card's picture: its own, else its kind's
local CatPassLayout = {}

CatPassLayout.FLAG = "passLayout"
CatPassLayout.PAID_WORD = "Paid"
CatPassLayout.ROW_GAP = 12 -- design px clear between the Free and the Paid row
CatPassLayout.PIC_SHARE = 0.6 -- the top share of a card the picture is centred in
CatPassLayout.PIC_MARGIN = 6 -- design px the picture keeps clear of its zone's edges, in all
CatPassLayout.WORD_LINES = 2.05 -- lines of words the bottom share must hold, with their spacing
CatPassLayout.MIN_WORDS = 14 -- design px: the smallest the words may get
-- (switch shortMenuFit, issue 2744) on a short screen the picture takes the top half, so two lines of words such as
-- "Flower crown" or "2x Finish 1 h" fit the bottom half of an 86 px card
CatPassLayout.FIT_FLAG = "shortMenuFit"
CatPassLayout.SHORT_PIC_SHARE = 0.5
-- The picture of each kind of reward, for a reward whose own picture is not in the game yet.
CatPassLayout.KIND_PICTURES = table.freeze({
	outfit = "Bow",
	face = "Bow",
	back = "Bow",
	theme = "Build",
	crate = "Crate",
	other = "Gift",
}) :: { [string]: string }

export type Card = {
	picSize: number, -- design px, square
	picMiddle: number, -- design px from the card's top to the picture's centre
	wordsRoom: number, -- design px of the bottom share the words or the Claim pill may fill
	wordsSize: number, -- the words' text size
}

-- The list puts `pad` above and below the spacer, so the spacer makes up what is left of ROW_GAP after both.
function CatPassLayout.rowSpacer(pad: number): number
	return math.max(CatPassLayout.ROW_GAP - 2 * pad, 0)
end

function CatPassLayout.card(tileH: number, pic: number, words: number, share: number?): Card
	local zone = tileH * (share or CatPassLayout.PIC_SHARE)
	local room = math.floor(tileH - zone)
	return {
		picSize = math.max(math.min(pic, math.floor(zone - CatPassLayout.PIC_MARGIN)), 0),
		picMiddle = zone / 2,
		wordsRoom = room,
		wordsSize = math.max(
			math.min(words, math.floor(room / CatPassLayout.WORD_LINES)),
			CatPassLayout.MIN_WORDS
		),
	}
end

function CatPassLayout.picture(
	icon: string,
	wearKind: string?,
	crate: string?,
	has: (string) -> boolean
): string
	if has(icon) then
		return icon
	end
	local kind = if wearKind then wearKind elseif crate then "crate" else "other"
	return CatPassLayout.KIND_PICTURES[kind] or CatPassLayout.KIND_PICTURES.other
end

return CatPassLayout
