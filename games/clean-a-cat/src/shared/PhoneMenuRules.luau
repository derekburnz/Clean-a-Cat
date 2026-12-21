--!strict
-- PhoneMenuRules: the phone quick menu rework (switch phoneMenu, issue 3834; Derek 2026-12-21: "rework how menu
-- appears on mobile and move 2x money (and change image) and how starter pack shows").
--
-- On a short screen (a phone held sideways, Kit.screenScale) with the quick menu (hudQuick):
--   * every line of the left quick menu takes the same gap, the widest any line needs for its words, so the buttons
--     stand in lined-up columns like the tablet's grid instead of each line spreading its own way;
--   * the 2x money button (HUD/SideButtons "CoinBoost": the next coin pass, or the launch coin offer) and the Starter
--     Pack button (starterTile's quick menu button) leave the menu. They stand side by side as two offer tiles at the
--     right edge, straight under the goal card (or under the coin pill when no goal card shows), and step left of
--     Roblox's jump button where they would come down onto it (HUD/OfferStack). Nothing in the middle of the screen,
--     nothing over the thumbstick's zone, and the menu itself holds only menus.
-- On every screen the 2x money button's picture is the HUD coin with a big bold "x2" (x3, x4 for the next rungs),
-- drawn in code over the coin picture players already know from the coin pill (HUD/Icons Boost2x), in place of the
-- Shop card's two coin stacks with a small grey "2x" that read as nothing at 45 px. The Shop's own cards keep theirs.
-- Pure, so tests/specs/PhoneMenuRules.spec.luau covers it.
local PhoneMenuRules = {}

PhoneMenuRules.FLAG = "phoneMenu"
-- the two offers, left to right: the Starter Pack keeps the corner
PhoneMenuRules.OFFERS = table.freeze({ "CoinBoost", "Starter" })
PhoneMenuRules.GAP = 8 -- design px between the goal card (or the coin pill) and the tiles
PhoneMenuRules.JUMP_CLEAR = 8 -- real px kept between the tiles and the jump button
-- the Shop's coin pass pictures and the HUD picture each becomes
PhoneMenuRules.BOOST_ICONS = table.freeze({
	ShopCoins2x = "Boost2x",
	ShopCoins3x = "Boost3x",
	ShopCoins4x = "Boost4x",
})
-- the big word each HUD picture draws over the coin
PhoneMenuRules.BOOST_WORDS = table.freeze({
	Boost2x = "x2",
	Boost3x = "x3",
	Boost4x = "x4",
})

-- Whether button `window` is an offer tile now: the switch on, a short screen, and one of the two offers. The
-- Starter Pack only while starterTile made it a button (`starterTiled`); otherwise its own ad stays as it was.
function PhoneMenuRules.offer(
	on: boolean,
	short: boolean,
	window: string,
	starterTiled: boolean
): boolean
	if not on or not short then
		return false
	end
	if window == "Starter" then
		return starterTiled
	end
	return window == "CoinBoost"
end

-- The offer's place left to right (1 first), or nil for any other button.
function PhoneMenuRules.order(window: string): number?
	return table.find(PhoneMenuRules.OFFERS, window)
end

-- The HUD picture for a coin pass picture `icon`: the code-drawn coin with its big word while the switch is on,
-- else `icon` as it was.
function PhoneMenuRules.boostIcon(on: boolean, icon: string): string
	if not on then
		return icon
	end
	local icons: { [string]: string } = PhoneMenuRules.BOOST_ICONS :: any
	return icons[icon] or icon
end

-- One gap for every line: the widest of the gaps the lines asked for, never under `base`.
function PhoneMenuRules.lineGap(gaps: { number }, base: number): number
	local gap = base
	for _, each in gaps do
		gap = math.max(gap, each)
	end
	return gap
end

-- Where the tiles' box stands, in screen px from the top left: its right edge and its top. `under` is the bottom of
-- what they stand under (the goal card, or the coin pill) and `right` that piece's right edge; `height` the tiles'
-- drawn height with their words. `jumpTop` and `jumpLeft` are Roblox's jump button's top and left edge, or nil with
-- no jump button (a mouse, a controller): when the tiles would reach down beside the button, they step left of it.
function PhoneMenuRules.spot(
	under: number,
	right: number,
	gap: number,
	height: number,
	jumpTop: number?,
	jumpLeft: number?
): (number, number)
	local top = under + gap
	if jumpTop and jumpLeft and top + height > jumpTop - PhoneMenuRules.JUMP_CLEAR then
		right = math.min(right, jumpLeft - PhoneMenuRules.JUMP_CLEAR)
	end
	return right, top
end

return table.freeze(PhoneMenuRules)
