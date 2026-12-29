--!strict
-- StarterViewRules: what the starter pack's window and HUD button (UI/StarterWindow, issue 519) show, from
-- StarterRules and Design-Agent's starterpack.html. Three item cards joined by plus signs, each with its own shop
-- price; the total struck through and the saving, both worked out from the live prices and hidden if any price is
-- missing (so the saving is always true); one green "Get pack" button with the pack's price. The countdown is calm:
-- days, hours and minutes on the HUD (never seconds), seconds only inside the window, and nothing changes near the
-- end; with starterNoClock no time shows at all. No words say "hurry", "limited" or "72 hours". Pure, so tests/specs/StarterViewRules.spec.luau covers it.
local Passes = require(script.Parent:WaitForChild("Passes"))
local SaleRules = require(script.Parent:WaitForChild("SaleRules"))
local StarterRules = require(script.Parent:WaitForChild("StarterRules"))

local StarterViewRules = {}

StarterViewRules.WINDOW = "Starter"
StarterViewRules.TITLE = "Spa Starter Pack"
StarterViewRules.FINE = "Nothing random. All three are yours to keep."
-- Switch starterNoClock (issue 1069, Derek's plan answer of 2026-11-27, "same offer, no clock shown"): the offer still
-- ends 72 hours after the first join, but nothing on screen counts down; the chip and the window say NO_CLOCK.
StarterViewRules.NO_CLOCK_FLAG = "starterNoClock"
StarterViewRules.NO_CLOCK = "New player offer"
-- Switch starterPet (issue 1090, Derek 2026-11-27: "make it like a golden flashing pet or crate or something crazy"):
-- the pack also gives Midas, a golden pet found nowhere else (Model-Agent's CleanACat_Pet_Midas, Gameplay's grant). He
-- is the HUD card's one big picture and a fourth card in the window. He has no shop price, so he is never counted in
-- the struck total or the saving: those stay the three passes' own prices against the pack's.
StarterViewRules.PET_FLAG = "starterPet"
StarterViewRules.FINE_PET = "Nothing random. All four are yours to keep."
StarterViewRules.PET_ICON = "ShopStarterPet" -- an Icons name: Midas whole, with sparkles
-- Switch starterPlain (issue 4190, Derek 2026-12-23: "the sparkling gold part around starter pack is just obnoxious
-- and not needed remove it"): nothing gold sparkles, turns, pulses or sweeps round the pack. Midas is drawn from the
-- picture with no painted sparkles, the HUD ad has no rays and no glow, and the Shop card has no light sweep.
StarterViewRules.PLAIN_FLAG = "starterPlain"
StarterViewRules.PLAIN_ICON = "ShopStarterPetPlain" -- an Icons name: Midas whole, nothing round him

-- The Icons name to draw for `name`: with starterPlain the pack's Midas picture becomes the plain one; every other
-- picture is itself.
function StarterViewRules.picture(name: string, plain: boolean): string
	if plain and name == StarterViewRules.PET_ICON then
		return StarterViewRules.PLAIN_ICON
	end
	return name
end

-- Whether the HUD ad draws its gold glow behind the big picture, and the gold rays behind Midas: never with
-- starterPlain; the rays only behind Midas.
function StarterViewRules.glows(plain: boolean): boolean
	return not plain
end

function StarterViewRules.rays(icon: string, plain: boolean): boolean
	return not plain and icon == StarterViewRules.PET_ICON
end

-- Whether floating Midas has the soft shadow under him: never with starterPlain. With the glow gone it stood alone and
-- read as an empty bar (issue 4294, Derek 2026-12-24: "random blank bar below start pack cat").
function StarterViewRules.shadowed(plain: boolean): boolean
	return not plain
end

export type Item = {
	key: string, -- a Passes key
	name: string,
	what: string,
	does: string, -- (shopCheapFirst) what it does in a word or two, under its picture on the Shop's card
	icon: string, -- an Icons name
	badge: string?, -- "x2", "+1"
	price: number?, -- the pass's own Robux price, nil while unknown
	note: string?, -- shown in place of a price on a card that has none of its own (Midas)
}

type Look = { name: string, what: string, does: string, icon: string, badge: string? }
local LOOK: { [string]: Look } = {
	GoldenSponge = {
		name = "Golden Sponge",
		what = "Gold bubbles, +20% on hand washes",
		does = "+20% coins",
		icon = "ShopGoldenSponge",
	},
	SecondPetSlot = {
		name = "2nd pet slot", -- short enough for the small phone Shop card (issue 838)
		what = "One more pet for you and each helper",
		does = "+1 pet slot",
		icon = "ShopPetSlot2",
		badge = "+1",
	},
	-- Derek 2026-11-27: "remove the golden sponge from starter pack it seems lame replace with something else"; the
	-- card is ready for Gameplay's CONTENTS change (Second Builder in, Golden Sponge out)
	SecondBuilder = {
		name = "Second Builder",
		what = "Two builds at the same time",
		does = "2 builds",
		icon = "ShopBuilder2",
	},
	-- (builderGone, issue 4735) the Extra Worker in the Second Builder's place; the picture carries its own +1
	Lou = {
		name = "Extra Worker",
		what = "One more helper to wash cats",
		does = "+1 helper",
		icon = "ShopExtraWorker",
	},
	DoubleCoins = {
		name = "2x Coins",
		what = "Double coins on cats you wash by hand",
		does = "Double pay",
		icon = "ShopCoins2x",
		badge = "x2",
	},
	-- (starterTriple, issue 2360) 3x Coins in place of 2x Coins
	TripleCoins = {
		name = "3x Coins",
		what = "Triple coins on cats you wash by hand",
		does = "Triple pay",
		icon = "ShopCoins3x",
		badge = "x3",
	},
}

local function whole(raw: unknown): number?
	if type(raw) ~= "number" or raw ~= raw or raw <= 0 or raw == math.huge then
		return nil
	end
	return math.floor(raw)
end

-- The three cards in the pack's order now (StarterRules.contents: with starterBuilder the Second Builder replaces the
-- Golden Sponge, issue 1097). `price(key)` reads the pass's price attribute; `isOn` is LiveFlags.isOn.
function StarterViewRules.items(
	price: (key: string) -> unknown,
	isOn: ((key: string) -> boolean)?
): { Item }
	local out: { Item } = {}
	for _, key in StarterRules.contents(isOn) do
		local look = LOOK[key]
		if look then
			table.insert(out, {
				key = key,
				name = look.name,
				what = if key == "GoldenSponge"
					then Passes.spongeText(look.what, isOn)
					else Passes.coinsText(look.what, isOn), -- (coinsAll) 2x Coins: "every cat"
				does = Passes.spongeText(look.does, isOn),
				icon = look.icon,
				badge = look.badge,
				price = whole(price(key)),
			})
		end
	end
	return out
end

-- Midas's card in the window: no price (he is not sold alone), a "Bonus" tag.
function StarterViewRules.petItem(): Item
	return {
		key = "Midas",
		name = "Midas",
		what = "A golden pet that shines",
		does = "Gold pet",
		icon = StarterViewRules.PET_ICON,
		badge = "Bonus",
		price = nil,
		note = "Pack only",
	}
end

-- The window's small print, with or without Midas.
function StarterViewRules.fine(withPet: boolean): string
	return if withPet then StarterViewRules.FINE_PET else StarterViewRules.FINE
end

-- The pack's own price, or nil while it is unknown (then there is no button to press).
function StarterViewRules.packPrice(raw: unknown): number?
	return whole(raw)
end

-- The struck total and the saving in percent rounded down to a multiple of 5 (issue 2863), or nil, nil when any price
-- is missing or the pack does not save; nil percent when it shows under 5.
function StarterViewRules.saving(items: { Item }, pack: number?): (number?, number?)
	if pack == nil or #items == 0 then
		return nil, nil
	end
	local total = 0
	for _, item in items do
		local p = item.price
		if p == nil then
			return nil, nil
		end
		total += p
	end
	if total <= pack then
		return nil, nil
	end
	local percent = SaleRules.shownPercent((1 - pack / total) * 100)
	return total, if percent > 0 then percent else nil
end

-- (starterTriple, issue 2360; Review-QA on PR 2355) A struck price must be a real price the item goes back to
-- (SaleRules), and the pack never sold at the sum of its parts, so with the switch on that sum is shown in plain
-- words, never struck through, and no SAVE tag is drawn: the window says "Worth N Robux on their own", the HUD ad
-- shows only the pack's price.
function StarterViewRules.plain(isOn: ((key: string) -> boolean)?): boolean
	return isOn ~= nil and isOn(StarterRules.TRIPLE_FLAG)
end

function StarterViewRules.worthText(total: number): string
	return `Worth {total} Robux on their own`
end

function StarterViewRules.saveText(percent: number): string
	return `Bundle · save {percent}%`
end

function StarterViewRules.buyText(pack: number): string
	return `{pack} Robux · Get pack`
end

-- Seconds left, never below 0.
function StarterViewRules.left(endsAt: unknown, now: number): number
	if type(endsAt) ~= "number" or endsAt ~= endsAt then
		return 0
	end
	return math.max(0, math.floor(endsAt - now))
end

-- Seconds to wait until `left` is the next whole second: a plain one second wait drifts a little later each time, so
-- the clock went from 1:15 to 1:13 now and then (issue 4747). One second with no end to count to.
local JUST_PAST = 0.02
function StarterViewRules.untilNext(endsAt: unknown, now: number): number
	if type(endsAt) ~= "number" or endsAt ~= endsAt or endsAt <= now then
		return 1
	end
	return (endsAt - now) % 1 + JUST_PAST
end

-- The HUD chip: "1d 20h", "5h 12m", "12m"; never seconds (no ticking on the HUD). "1m" in the last minute.
function StarterViewRules.hudText(seconds: number): string
	local days = seconds // 86400
	local hours = (seconds % 86400) // 3600
	local minutes = (seconds % 3600) // 60
	if days > 0 then
		return `{days}d {hours}h`
	elseif hours > 0 then
		return `{hours}h {minutes}m`
	end
	return `{math.max(1, minutes)}m`
end

-- The window's line: "Ends in 1d 20h", "Ends in 5h 12m", "Ends in 12m". Minutes at most, like the HUD chip, so
-- nothing ticks in front of the player (Review-QA on PR 620).
function StarterViewRules.windowText(seconds: number): string
	return `Ends in {StarterViewRules.hudText(seconds)}`
end

-- (switch starterTwenty, issue 4746, Derek 2026-12-27: "have a timer") The 20 minutes left as "19:35", down to "0:00". It
-- shows although starterNoClock is on: that call was about the 72 hours. Nothing else changes near the end.
StarterViewRules.TWENTY_FLAG = StarterRules.TWENTY_FLAG

function StarterViewRules.clockText(seconds: number): string
	if seconds >= 3600 then
		return StarterViewRules.hudText(seconds)
	end
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

-- The HUD chip with the switch starterNoClock in `calm`: NO_CLOCK, else the time left (hudText). `clock` is
-- starterTwenty: always the time left, with its seconds.
function StarterViewRules.hudNote(seconds: number, calm: boolean, clock: boolean?): string
	if clock then
		return StarterViewRules.clockText(seconds)
	end
	return if calm then StarterViewRules.NO_CLOCK else StarterViewRules.hudText(seconds)
end

-- The window's line the same way: NO_CLOCK, else "Ends in ..." (windowText).
function StarterViewRules.windowNote(seconds: number, calm: boolean, clock: boolean?): string
	if clock then
		return `Ends in {StarterViewRules.clockText(seconds)}`
	end
	return if calm then StarterViewRules.NO_CLOCK else StarterViewRules.windowText(seconds)
end

-- How many times the HUD button bobs as it appears this visit: 3 on the first visit, 1 on the next two, and never
-- once the player has opened the window or after three visits (the caller owns the limit, Effects/Attention).
function StarterViewRules.bobs(visits: unknown, opened: boolean): number
	if opened or type(visits) ~= "number" then
		return 0
	end
	if visits <= 1 then
		return 3
	end
	return if visits <= 3 then 1 else 0
end

-- Switch starterClear (issue 1166): the starter ad steps aside while it would cover a counter card or its cat (Sync's
-- Studio run on 0d564b9: on an iPhone 13 the floating ad hid place 3's card and cat, on an iPad place 2's card). A
-- box is in screen px; the ad comes back only after CLEAR_HOLD seconds with nothing under it, so a camera swing does not
-- make it blink.
StarterViewRules.CLEAR_FLAG = "starterClear"
StarterViewRules.CLEAR_MARGIN = 8 -- px around the ad
StarterViewRules.CLEAR_HOLD = 1 -- seconds
StarterViewRules.CLEAR_EVERY = 0.2 -- seconds between checks

export type Box = { x0: number, y0: number, x1: number, y1: number }

-- The screen box a counter card and its cat take: the card (its size around its centre) down to the cat's middle,
-- with half a card's height below that for the cat's body.
function StarterViewRules.spotBox(card: Vector2, cat: Vector2, size: Vector2): Box
	local half = size / 2
	return {
		x0 = math.min(card.X, cat.X) - half.X,
		x1 = math.max(card.X, cat.X) + half.X,
		y0 = math.min(card.Y, cat.Y) - half.Y,
		y1 = math.max(card.Y, cat.Y) + half.Y,
	}
end

-- Whether the ad's box, grown by `margin` px, touches any of the spots.
function StarterViewRules.covers(ad: Box, spots: { Box }, margin: number): boolean
	for _, spot in spots do
		if
			spot.x1 > ad.x0 - margin
			and spot.x0 < ad.x1 + margin
			and spot.y1 > ad.y0 - margin
			and spot.y0 < ad.y1 + margin
		then
			return true
		end
	end
	return false
end

-- Whether the ad is aside now: at once while it covers something, then until CLEAR_HOLD seconds after it last did.
function StarterViewRules.aside(covering: boolean, lastCover: number?, now: number): boolean
	if covering then
		return true
	end
	return lastCover ~= nil and now - lastCover < StarterViewRules.CLEAR_HOLD
end

-- Switch starterSolid (issue 1578, Derek 2026-12-03: "sometimes the starter pack turns grayed out and cant click
-- randomly", and 2026-12-04: "the starter pack still randomly grays out not sure why"): the only thing that ever
-- greyed the ad was the counter check above, each time a waiting cat's card came under it as the camera moved. With
-- the switch on the ad never fades and never steps aside for a counter card: it is solid and takes its tap all the
-- time it shows, on every screen, as it already is in a phone's top row (hudCompact).
StarterViewRules.SOLID_FLAG = "starterSolid"

-- Whether the ad gives way (steps aside, or goes see-through with starterStay) to a counter card under it.
function StarterViewRules.yields(clearOn: boolean, solidOn: boolean, topRow: boolean): boolean
	return clearOn and not solidOn and not topRow
end

-- Switch starterStay (issue 1510, Derek 2026-12-02: "sometimes starter pack on side dissapears"; HUD/StarterAd.STAY_FLAG):
-- the ad stays on screen while the offer is open. Over a counter card it is drawn see-through instead of hidden, and
-- when it would not fit under the quest tracker it sits beside the tracker.
StarterViewRules.GHOST = 0.6 -- how much of each piece goes: 0 is solid, 1 is gone

-- A piece's see-through amount while the ad is over a counter card, from its usual one (0 solid, 1 not drawn).
function StarterViewRules.ghost(usual: number): number
	local clamped = math.clamp(usual, 0, 1)
	return 1 - (1 - clamped) * (1 - StarterViewRules.GHOST)
end

-- Whether the ad goes beside the quest tracker: only with the switch on, with the tracker showing (`reserved` > 0
-- design px), and when less than `least` of the ad would fit under it (`fit`, 1 is all of it). An ad that is beside it
-- already (`was`) stays there until BACK_ROOM times that much fits: its words do not shrink with it, so a small ad
-- measures a little taller than a large one, and at the edge it jumped between the two places on every frame (issue 4718).
local BACK_ROOM = 1.2
function StarterViewRules.beside(
	fit: number,
	least: number,
	reserved: number,
	stay: boolean,
	was: boolean?
): boolean
	return stay and reserved > 0 and fit < (if was then least * BACK_ROOM else least)
end

-- Switch adJumpClear (issue 1321, Sync-Agent's sweep 7: on an iPhone 7 the ad sat over Roblox's jump button, so a tap
-- meant to jump could open a purchase). On a touch screen, when the ad's bottom edge would come down into the jump
-- button's zone (the bottom JUMP_REAL real px of the screen, or what the button's own place needs when it can be
-- measured), the ad moves left by JUMP_SIDE real px, clear of the button, instead of shrinking or hiding: Sync found the
-- first version (a taller clearance) hid the ad for good on an iPhone 7, where Derek wants it always shown on dev.
StarterViewRules.JUMP_FLAG = "adJumpClear"
StarterViewRules.JUMP_REAL = 150 -- real px: the button's top on a phone, with room to spare
StarterViewRules.JUMP_MARGIN = 12 -- real px above the measured button
StarterViewRules.JUMP_MAX = 260 -- real px: a reading above this is not the jump button
StarterViewRules.JUMP_SIDE = 140 -- real px: the button's width and its margin from the right edge, with room to spare

-- The zone's height in real px from the screen's bottom; `measured` is the button's own reading or nil.
function StarterViewRules.jumpReach(measured: number?): number
	local real = StarterViewRules.JUMP_REAL
	if measured and measured > 0 and measured <= StarterViewRules.JUMP_MAX then
		real = math.max(real, measured + StarterViewRules.JUMP_MARGIN)
	end
	return real
end

-- Real px the ad moves left: JUMP_SIDE while its bottom edge (`adBottom`, screen px from the top) reaches into the
-- zone above `screenBottom`, else 0.
function StarterViewRules.jumpSide(adBottom: number, screenBottom: number, reach: number): number
	if adBottom > screenBottom - reach then
		return StarterViewRules.JUMP_SIDE
	end
	return 0
end

-- Switch starterTile (issue 3207, Derek's phone test of 2026-12-15: "can already tell in phone test the starter pack is
-- too in the middle of screen"). On a short screen (a phone held sideways) hudCompact put the ad in the top row, left
-- of the coins and the goal card: near the top middle, over the player. With the switch on, there the offer is a small
-- picture button at the end of the quick menu on the left instead (HUD/SideButtons: Midas and the word "Starter"), and
-- the floating ad hides. A tap opens the Starter Pack window, never a purchase prompt. Taller screens keep the ad at
-- the right edge under the goal card. Without the quick menu (hudQuick), and while the coin offer has the ad's spot
-- (coinOffer: the Starter Pack is in the Shop only), nothing changes.
StarterViewRules.TILE_FLAG = "starterTile"
StarterViewRules.TILE_ORDER = 90 -- its place in the quick menu: last
StarterViewRules.TILE_ACROSS = 4 -- buttons a line on a short screen once the quick menu holds more than TILE_FULL
StarterViewRules.TILE_FULL = 6 -- a short screen's 3 by 2

-- Whether the offer is a quick menu button and not the floating ad.
function StarterViewRules.tiled(
	tileOn: boolean,
	short: boolean,
	quick: boolean,
	coinOffer: boolean
): boolean
	return tileOn and short and quick and not coinOffer
end

-- Buttons a line in the quick menu on a short screen: `usual`, or TILE_ACROSS when the Starter button made a seventh,
-- so no third line comes down over the thumbstick.
function StarterViewRules.across(usual: number, count: number, tiled: boolean): number
	if tiled and count > StarterViewRules.TILE_FULL then
		return math.max(usual, StarterViewRules.TILE_ACROSS)
	end
	return usual
end

-- Switch starterHero (issue 3803, Derek 2026-12-21: "sell the starter pack in the banner better showing the savings and
-- all it gives since its a long empty banner"): the Shop's Featured big card for the pack (UI/ShopLook hero, drawn by
-- UI/StarterHero) shows every item inside as a picture with its badge (Midas too with starterPet), a green "Save N
-- Robux" chip and the parts' worth in plain words. The saving is against the passes' own prices today, read live from
-- Roblox (the same sum the window shows as "Worth N Robux on their own"), so it is always true: nothing is struck
-- through (the 2026-12-09 starterTriple decision) and no chip shows while a price is missing or the pack saves nothing.
StarterViewRules.HERO_FLAG = "starterHero"

-- Switch starterBuyNow (issue 4139, Derek 2026-12-23: "no need for a 2nd popup after clicking the 99 robux that should
-- prompt to buy instead of showing the 2nd screen, the 2nd screen should only be if they click info"): on the Shop's
-- Starter Pack card (Featured, and the Passes tab with starterInPasses) the price button asks the server for Roblox's
-- buy prompt at once, the same request the window's Get pack button sends, and Roblox's prompt is the player's
-- confirm. The window (every item, the worth line) opens from an "i" on the card. The HUD's Starter Pack button
-- still opens the window.
StarterViewRules.BUY_NOW_FLAG = "starterBuyNow"
StarterViewRules.BUY_KIND = "starterbuy" -- what the Shop tells its controller when the card's price is tapped
StarterViewRules.INFO_SAYS = "Spa Starter Pack: see what is inside"

function StarterViewRules.cardBuySays(name: string, price: number): string
	return `Buy {name}, {price} Robux`
end

-- The parts' worth and the Robux saved, or nil, nil (from `saving`: every price known and the pack below the sum).
function StarterViewRules.saved(items: { Item }, pack: number?): (number?, number?)
	local total = StarterViewRules.saving(items, pack)
	if total == nil or pack == nil then
		return nil, nil
	end
	return total, total - pack
end

function StarterViewRules.savedText(robux: number): string
	return `Save {robux} Robux`
end

-- The plain line beside the chip: what the parts cost one by one, never struck.
function StarterViewRules.aloneText(total: number): string
	return `{total} Robux on their own`
end

return table.freeze(StarterViewRules)
