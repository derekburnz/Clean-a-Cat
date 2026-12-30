--!strict
-- StarterAd: the starter pack's small ad on the right of the HUD (issue 739, Derek's ask of 2026-11-26: "a little ad on
-- the side for the starter pack" in place of a gift button), behind the switch hudTidy with starterPack and passes. A
-- card under the coins: a "Starter Pack" ribbon, the three things in the pack, the shop total struck through beside the
-- pack's price, a "Save N%" tag and a calm time-left chip. A tap opens the Spa Starter Pack window, which breaks the
-- pack down item by item.
--
--   StarterAd.build(root, open)   makes the card once, hidden; open() runs when it is pressed
--   StarterAd.onBuy(fn)           with starterCard: fn runs when the card itself is tapped (the purchase prompt)
--   StarterAd.set(items, pack)    the three items (StarterViewRules) and the pack's price, or nil while unknown
--   StarterAd.setNote(text)       the time-left chip (StarterViewRules.hudNote), nil hides it
--   StarterAd.setAside(on)        hides it with the side buttons during a wash
--   StarterAd.button()            the pressable card (StarterController's bob, the tutorial's pointer)
--
-- The numbers are always true: the struck total and the saving come from StarterViewRules.saving, from the live shop
-- prices, and both hide when any price is missing. No words say "hurry" or "limited", and nothing opens by itself.
-- Its size follows the HUD's screen scale with a smaller card on a short screen, so it never crowds a phone, and it
-- stays well above the jump button.
--
-- Switch starterCard (issue 1080, Derek 2026-11-27: "the bobbing of the starter pack is a little too insane make it
-- show one thing cool maybe with a dark background no bobbing, remove the little sparkle at top and show the cost give
-- an info button to have it popup with more detailed breakdown but if they click the card just prompt them to
-- purchase"): a dark card with one big picture (the Golden Sponge on a gold glow) in place of the three small ones,
-- the true price (struck shop total beside it when known), no time chip, and a round "i" in its top-right corner that
-- opens the Spa Starter Pack window with the item by item breakdown. A tap anywhere else on the card asks the server
-- for Roblox's purchase prompt (StarterController, RequestStarter), which shows the price again before any charge.
-- StarterController does not bob it (the bob's sparkles were the "little sparkle at top").
--
-- Switch starterPet (issue 1090, Derek 2026-11-27: "don't use a sponge as the image make it like a golden flashing pet
-- or crate or something crazy"): the big picture is Midas, the golden pet the pack gives (found nowhere else), with gold
-- rays turning slowly behind him and his glow pulsing. With Reduced Motion, Less screen shake or Less sparkle the rays
-- and the glow stand still. The card itself never moves.
--
-- Switch starterFloat (issue 1119, Derek 2026-11-27: "make the starter pack a bigger cat image and no box just the
-- floating cat and price with price slash and infoo"), with starterCard: no card. A bigger Midas floats on his glow
-- with a soft shadow under him, the words "Starter Pack" and the prices are drawn in outlined words so they read over
-- any background, the struck shop total shows only when StarterViewRules.saving says it is true, and the round "i"
-- stays. A tap on Midas or his price asks for the purchase prompt, the "i" opens the breakdown. Nothing bobs.
--
-- Switch starterClear (issue 1166, Sync's Studio run on 0d564b9): the ad sits over the counter's right end on a phone
-- and an iPad, where it hid a waiting cat and its counter card. A few times a second the ad's box is checked against
-- every counter card drawn now and its cat (CounterCard.live, StarterViewRules.covers); while one is under it the ad
-- steps aside, and it comes back a second after the view is clear. Nothing else about it changes.
--
-- Switch starterStay (issue 1510, Derek 2026-12-02: "sometimes starter pack on side dissapears"): the ad stays on
-- screen for as long as the offer is open and no wash or window is up. Two things used to take it away. Over a counter
-- card or its cat (starterClear) it now turns see-through and takes no taps, so the cat behind it can be seen and
-- tapped and no tap meant for the cat opens a purchase; it is solid again a second after the view is clear. And where
-- it does not fit under the quest tracker (a phone held sideways) it sits beside the tracker instead of hiding.
--
-- Switch coinOffer (issue 1807, CoinOfferRules): while it is on this spot is the launch coin offer's, and the Starter
-- Pack's ad is in the Shop only. The same card, placed, fitted and stepped aside the same way, shows one pass: its
-- picture, its name on the ribbon and the price Roblox charges, with the regular price struck beside it only when
-- CoinOfferRules gives one. No SAVE tag, no time chip, no rays. A tap asks for the purchase prompt and the "i" opens
-- the Shop on that pass (StarterAd.onOffer); with no offer to show the spot is empty.
--   StarterAd.setOffer(on, offer)   on: the offer has the spot; offer: what to show, or nil for nothing
--   StarterAd.onOffer(buy, info)    buy(key) on a tap of the card, info(key) on a tap of the "i"
--
-- Switch starterStack (issue 4747, StarterStackRules): on every screen the offer is the pile of the pack's things with
-- the time and a rainbow price (HUD/StarterStack), in place of this card and of the quick menu's Starter button. This
-- module still says when it shows and what its taps do; it never steps aside for a counter card.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuilderGoneRules = require(Shared:WaitForChild("BuilderGoneRules"))
local CoinOfferRules = require(Shared:WaitForChild("CoinOfferRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OfferBesideRules = require(Shared:WaitForChild("OfferBesideRules"))
local Passes = require(Shared:WaitForChild("Passes"))
local StarterRules = require(Shared:WaitForChild("StarterRules"))
local StarterStackRules = require(Shared:WaitForChild("StarterStackRules"))
local StarterViewRules = require(Shared:WaitForChild("StarterViewRules"))

local Comfort = require(script.Parent.Parent:WaitForChild("Comfort"))
local CounterCard = require(script.Parent.Parent:WaitForChild("CounterCard"))
local GroupTile = require(script.Parent:WaitForChild("GroupTile"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))
local Motion = require(script.Parent.Parent:WaitForChild("Motion"))
local QuestTracker = require(script.Parent:WaitForChild("QuestTracker"))
local StarterStack = require(script.Parent:WaitForChild("StarterStack"))
local TextRoom = require(script.Parent.Parent:WaitForChild("TextRoom"))

local StarterAd = {}

StarterAd.FLAG = "hudTidy"
StarterAd.CARD_FLAG = "starterCard"
StarterAd.FLOAT_FLAG = "starterFloat"
StarterAd.STAY_FLAG = "starterStay" -- never hides over a counter card or for the quest tracker (issue 1510)
StarterAd.STRIP_FLAG = "starterStrip" -- the card's big picture gets a row of small pictures of the pack's other items under it
-- (switch padAdSafe, issue 3293) a gamepad's A on the ad opens the window that explains the offer (the Shop on the coin
-- pass, the Starter Pack window) instead of sending the purchase request; the ad is marked RobuxBuy, so a window's
-- first pick (gamepadSafeBuy) never lands on it either. Mouse and touch keep the one tap buy.
StarterAd.PAD_FLAG = "padAdSafe"
StarterAd.HERO = "Sponge" -- the one big picture: the Golden Sponge, the pack's best item
local FLAGS = { "gameHud", "hudTidy", StarterRules.FLAG, "passes" }
local MIN_REACH = 48 -- design px: the "i" button's tap area, at least REACH_REAL real px however small the card is drawn
local REACH_REAL = 46

local EDGE = 22 -- design px from the root's right edge, as the coins
local TOP = 108 -- design px from the root's top: under the coin pill and the friend tag
-- With the quest tracker (switch questTracker, issue 1250) showing in that place, the card starts below it.
local function top(): number
	return TOP + QuestTracker.reserved()
end
-- Issue 857: in a small Studio window or on a short phone the card ran off the bottom of the screen. It shrinks to fit
-- the room between TOP and the bottom edge (on a touch screen, above the jump button's corner), and hides when even
-- MIN_FIT of its size would not fit; the Shop still sells the pack.
local BOTTOM_ROOM = 120 -- design px kept clear above the bottom edge on a touch screen: the jump button's top
local BOTTOM_EDGE = 16 -- design px kept clear with a mouse or a controller, where no jump button is drawn
local FLOAT_ROOM = 8 -- starterFloat: design px more above the jump button (they touched on an iPhone 7, Sync on 1119)
local CHIP_HANG = 13 -- design px: the time chip hangs half its height under the card
local MIN_FIT = 0.6
-- Switch hudCompact (issues 1575 and 1578, Derek 2026-12-03: "shrink starter pack a little and make sure its on side
-- of screen not middle" and "sometimes the starter pack turns grayed out and cant click randomly"): on a short screen
-- the ad sits in the top row, just left of the coin pill and the (smaller) quest tracker, over the back wall, and is
-- drawn small enough to end above COMPACT_BOTTOM. It never moves beside the tracker into the middle of the view, where
-- it sat over the counter and went see-through each time a cat came under it.
local COMPACT_FLAG = "hudCompact"
local COMPACT_TOP = 8 -- design px: level with the coin pill
local COMPACT_BOTTOM = 170 -- design px: the top band, above the counter in the usual camera
local COMPACT_MIN_FIT = 0.3
local COMPACT_MIN_TAP = 48 -- real px: the whole card is the buy tap, so its height never drops under a 44 px tap
local COMPACT_GAP = 40 -- design px left of the coin pill or the tracker, whichever reaches further
local COMPACT_TRACKER = 232 -- design px from the right edge to the compact quest tracker's left side (14 + 256 x 0.85)
local topRow = false -- hudCompact on a short screen: the ad is in the top row
local RED = Color3.fromHex("E0475B")
local GREEN = Color3.fromHex("2E9E46")
local RIBBON_TOP, RIBBON_BOTTOM = Color3.fromHex("FF9CC6"), Color3.fromHex("FF6FA8")
local TAG_TOP, TAG_BOTTOM = Color3.fromHex("FFE98F"), Color3.fromHex("FFC94D")
-- starterCard: the dark card, its gold edge and glow, and price colours that read on it (contrast 4.5 or more)
local DARK_TOP, DARK_BOTTOM = Color3.fromHex("4A2B78"), Color3.fromHex("2A1745")
local DARK_RED = Color3.fromHex("FF9AA8")
local DARK_GREEN = Color3.fromHex("8CF06B")
-- starterPet: the rays behind Midas and his glow's pulse
local RAY_COUNT = 6 -- bars through the middle, so 12 rays
local RAY_TURN = 18 -- degrees a second: one turn in 20 s, slow enough to read as a shine, not a spin
local PULSE_SECONDS = 1.6
local GLOW_STILL = 0.55 -- the glow's see-through amount when still; the pulse swings it from 0.4 to 0.7
local INFO_SIZE = 34 -- design px: the round "i"; its button around it keeps a 46 real px tap area

-- Design px: a short screen (a phone held sideways, drawn at 0.75) and a full one. Model icons stay 48 real px or
-- more: 64 design px at 0.75, 52 at 1.0.
local SIZES = {
	short = {
		width = 232,
		ribbon = 30,
		ribbonText = 20,
		icon = 64,
		strip = 44,
		gap = 6,
		price = 26,
		was = 21,
		tag = 20,
		hero = 96,
		float = 140, -- starterFloat: Midas's size with no card around him
		floatWidth = 200,
	},
	full = {
		width = 204,
		ribbon = 28,
		ribbonText = 19,
		icon = 52,
		strip = 40,
		gap = 6,
		price = 26,
		was = 20,
		tag = 19,
		hero = 84,
		float = 124,
		floatWidth = 176,
	},
}
type Sizes = typeof(SIZES.short)

type Parts = {
	holder: Frame,
	scale: UIScale,
	card: TextButton,
	ribbon: TextLabel,
	icons: Frame,
	boxes: { Frame },
	prices: Frame,
	was: TextLabel,
	now: TextLabel,
	tag: TextLabel,
	note: TextLabel,
	hero: Frame,
	glow: Frame,
	rays: Frame,
	picture: Frame,
	info: TextButton,
	tint: UIGradient,
	edge: UIStroke,
	ribbonInk: UIStroke,
	pad: UIPadding,
	stack: UIListLayout,
	shadow: Frame,
	inks: { UIStroke },
	hit: TextButton,
	press: UIScale,
}

local parts: Parts? = nil
local items: { StarterViewRules.Item } = {}
local pack: number? = nil
local noteText: string? = nil
local aside = false
local hush = false -- a landscape phone with Suds's bubble up (StarterAd.setHush)
local covering = false -- starterClear: the ad would cover a counter card or its cat (StarterViewRules.covers)
local lastCover: number? = nil -- os.clock() when it last did
local adBox: StarterViewRules.Box? = nil -- the ad's screen box when last shown, kept while it is aside
local drawn: { string } = {}
local jumpShift = 0 -- real px adJumpClear moved the card left of the jump button
local infoBaseY = 0 -- design px: where redraw puts the "i", before adInfoClear moves it
local infoShift = 0 -- design px adInfoClear moved the "i" down so it never covers the SAVE tag
local tooSmall = false -- true while the card would not fit even at MIN_FIT
local beside = false -- starterStay: no room under the quest tracker, so the ad sits to its left
local pinned: boolean? = nil -- StarterAd.setCover: the UI gate's stand-in for a counter card under the ad
-- starterStay: what each piece's see-through amounts were before the ad was drawn see-through over a counter card
local ghosted: { [Instance]: { [string]: number } } = {}
local buyHandlers: { () -> () } = {}
local heroDrawn = "" -- the Icons name the big picture shows now
local shine: RBXScriptConnection? = nil -- starterPet: turns the rays and pulses the glow while the card shows
-- coinOffer: whether the offer has this spot, what it shows now, and who hears its taps
local coin = {
	on = false,
	offer = nil :: CoinOfferRules.Offer?,
	buy = nil :: ((key: string) -> ())?,
	info = nil :: ((key: string) -> ())?,
}

-- The big picture's Icons name: Midas with starterPet, else the Second Builder's picture once it replaced the Golden
-- Sponge in the pack (starterBuilder, issue 1097; the Extra Worker's with builderGone), else the Golden Sponge.
function StarterAd.heroIcon(): string
	local offer = if coin.on then coin.offer else nil
	if offer then
		return offer.icon -- coinOffer: the pass's own picture
	end
	if LiveFlags.isOn(StarterViewRules.PET_FLAG) then
		return StarterViewRules.PET_ICON
	end
	if not LiveFlags.isOn(StarterRules.BUILDER_FLAG) then
		return StarterAd.HERO
	end
	return if BuilderGoneRules.on(LiveFlags.isOn) then "ShopExtraWorker" else "ShopBuilder2"
end

local function allOn(): boolean
	if coin.on then
		-- coinOffer: the offer has the spot, and the Starter Pack is in the Shop only
		return coin.offer ~= nil
			and LiveFlags.isOn("gameHud")
			and LiveFlags.isOn(StarterAd.FLAG)
			and LiveFlags.isOn(Passes.FLAG)
	end
	for _, name in FLAGS do
		if not LiveFlags.isOn(name) then
			return false
		end
	end
	local ends = Players.LocalPlayer:GetAttribute(StarterRules.ENDS_ATTRIBUTE)
	if ends == nil or ends == false then
		return false
	end
	-- owning any of the pack's passes takes the ad away at once, as the server's StarterRules.offered does a moment
	-- later, so it never shows again after a purchase (Derek 2026-11-27: "make sure starter pack hud disappears and
	-- never appears again after purchase")
	for _, key in StarterRules.contents(LiveFlags.isOn) do
		if Players.LocalPlayer:GetAttribute(Passes.ATTRIBUTE_PREFIX .. key) == true then
			return false
		end
	end
	-- starterFloat: with no card behind it, a missing price would leave Midas over an empty space and his shadow
	-- (Derek's Studio test of 2026-11-27); no price, no ad, and the Shop still sells the pack
	if pack == nil and StarterAd.floating() then
		return false
	end
	return true
end

-- Whether the dark card with one picture and the buy tap is on (switch starterCard).
function StarterAd.calm(): boolean
	return coin.on or LiveFlags.isOn(StarterAd.CARD_FLAG) -- coinOffer: always the one-picture card
end

-- Whether that card is gone and Midas floats with his price (switch starterFloat, which needs starterCard).
function StarterAd.floating(): boolean
	return StarterAd.calm() and LiveFlags.isOn(StarterAd.FLOAT_FLAG)
end

local function stays(): boolean
	return LiveFlags.isOn(StarterAd.STAY_FLAG)
end

-- starterStay: over a counter card the ad is drawn see-through and takes no taps, instead of hiding.
local function ghost(): boolean
	return covering and stays()
end

-- starterStack: the offer is the pile (HUD/StarterStack), here and in place of the quick menu's button.
local function stackMode(): boolean
	return StarterStackRules.on(LiveFlags.isOn, coin.on)
end

-- starterTile (issue 3207): on a short screen with the quick menu the offer is a button there (HUD/SideButtons) and
-- this ad hides.
local tileListeners: { () -> () } = {}
local tileWas = false
local coinTileWas = "" -- coinOfferTile: the offer the quick menu showed at the last redraw, as key and price
local COIN_BUTTON_FLAG = "coinBoostButton" -- CoinBoostViewRules.FLAG: the quick menu button the offer stands in
local function tileMode(): boolean
	if stackMode() then
		return false
	end
	local _, short = Kit.screenScale()
	return StarterViewRules.tiled(
		LiveFlags.isOn(StarterViewRules.TILE_FLAG),
		-- (offerBeside, issue 4579) a tablet too: its thumbs turn the camera where the ad stands
		short or OfferBesideRules.on(LiveFlags.isOn, short, UserInputService.TouchEnabled),
		LiveFlags.isOn("hudQuick"),
		coin.on
	)
end

-- coinOfferTile (issue 3241): on a short screen with the quick menu and its coin boost button, the coin offer is that
-- button (HUD/CoinTile gives it the offer's picture and price) and this card hides.
local function coinTileMode(): boolean
	if not coin.on or not LiveFlags.isOn(CoinOfferRules.TILE_FLAG) then
		return false
	end
	local _, short = Kit.screenScale()
	return CoinOfferRules.tiled(
		true,
		short,
		LiveFlags.isOn("hudQuick"),
		LiveFlags.isOn(COIN_BUTTON_FLAG) and LiveFlags.isOn(Passes.FLAG)
	)
end

-- starterTile: true while the offer stands in the quick menu: the mode is on and the pack is offered to this player.
function StarterAd.tiled(): boolean
	return tileMode() and allOn() and not GroupTile.wanted()
end

-- coinOfferTile: the coin offer the quick menu's coin boost button shows now in place of this card, or nil.
function StarterAd.coinTiled(): CoinOfferRules.Offer?
	if coinTileMode() and allOn() then
		return coin.offer
	end
	return nil
end

-- coinOfferTile: what a tap on that button does: the offer's "i" handler, which opens the Shop on the pass.
function StarterAd.coinInfo(key: string)
	local info = coin.info
	if info then
		info(key)
	end
end

-- starterTile: fn runs when StarterAd.tiled() may have changed (a pass bought, the clock ended, the coin offer).
-- coinOfferTile: and when StarterAd.coinTiled() may have.
function StarterAd.onTile(fn: () -> ())
	table.insert(tileListeners, fn)
end

-- Whether the ad is drawn at all.
local function showing(): boolean
	return allOn()
		and not GroupTile.wanted() -- (groupAsk, issue 4507) the group tile has the spot until a join or its X
		and not stackMode()
		and not tileMode()
		and not coinTileMode()
		and not aside
		and not (hush and StarterAd.floating())
		and not tooSmall
		and not (covering and not stays())
end

-- starterStay: where the ad stands. Under the quest tracker, or beside it (at the tracker's own height, to its left)
-- when nothing fits under it; adJumpClear's step left of the jump button still counts where it is the bigger one.
local function place(p: Parts, scale: number)
	if topRow then
		-- the coin pill's real left edge, measured: its holder sizes to nothing, the pill and its outline hang out of it
		-- The friend chip under it counts the same way where it comes down beside the card: as the invite button
		-- ("Invite a friend · +10%") it is wider than the tracker, and on a 667 px phone it covered the "i" (Studio
		-- check of 2026-12-06).
		local root = p.holder.Parent
		local coinReach = EDGE * scale
		if root and root:IsA("GuiObject") then
			local right = root.AbsolutePosition.X + root.AbsoluteSize.X
			local cardBottom = p.card.AbsolutePosition.Y + p.card.AbsoluteSize.Y
			for _, name in { "Coins", "Friends" } do
				local pill = root:FindFirstChild(name)
				if pill == nil or (pill:IsA("GuiObject") and not pill.Visible) then
					continue
				end
				for _, item in pill:GetDescendants() do
					if
						item:IsA("GuiObject")
						and item.Visible
						and item.AbsoluteSize.X > 0
						and (
							name == "Coins"
							or p.card.AbsoluteSize.Y <= 0
							or item.AbsolutePosition.Y < cardBottom
						)
					then
						coinReach = math.max(coinReach, right - item.AbsolutePosition.X)
					end
				end
			end
		end
		local reach = math.max(coinReach, COMPACT_TRACKER * scale) + COMPACT_GAP * scale
		p.holder.Position = UDim2.new(1, -reach, 0, COMPACT_TOP * scale)
		return
	end
	local y, shift = top(), jumpShift
	if beside then
		y = TOP
		shift = math.max(shift, QuestTracker.span() * scale)
	end
	p.holder.Position = UDim2.new(1, -(EDGE * scale + shift), 0, y * scale)
end

-- starterStay: puts back every see-through amount setGhost changed, so a redraw reads and writes the true ones.
local function unghost()
	for item, was in ghosted do
		for name, value in was do
			(item :: any)[name] = value
		end
	end
	table.clear(ghosted)
end

-- starterStay: draws every piece of the ad see-through (StarterViewRules.ghost) and remembers what it was.
local function setGhost(p: Parts)
	for _, item in p.holder:GetDescendants() do
		local was: { [string]: number } = {}
		if item:IsA("GuiObject") then
			was.BackgroundTransparency = item.BackgroundTransparency
			if item:IsA("ImageLabel") or item:IsA("ImageButton") then
				was.ImageTransparency = item.ImageTransparency
			elseif item:IsA("TextLabel") or item:IsA("TextButton") then
				was.TextTransparency = item.TextTransparency
				was.TextStrokeTransparency = item.TextStrokeTransparency
			end
		elseif item:IsA("UIStroke") then
			was.Transparency = item.Transparency
		end
		if next(was) ~= nil then
			ghosted[item] = was
			for name, value in was do
				(item :: any)[name] = StarterViewRules.ghost(value)
			end
		end
	end
end

function StarterAd.onBuy(fn: () -> ())
	table.insert(buyHandlers, fn)
end

-- (padAdSafe) whether a press came from a gamepad: the press's own input when Roblox gives it, else the player's
-- last input
function StarterAd.byPad(input: InputObject?): boolean
	if input ~= nil then
		local kind = input.UserInputType
		if kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 then
			return false
		end
		if string.sub(kind.Name, 1, 7) == "Gamepad" then
			return true
		end
	end
	return Comfort.input() == Enum.PreferredInput.Gamepad
end

function StarterAd.isOn(): boolean
	return LiveFlags.isOn("gameHud") and LiveFlags.isOn(StarterAd.FLAG)
end

local function label(name: string, parent: Instance, size: number, colour: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.AutomaticSize = Enum.AutomaticSize.XY
	l.Size = UDim2.fromOffset(0, 0)
	l.Font = Kit.FONT
	l.TextColor3 = colour
	l.TextSize = size
	l.Text = ""
	Kit.minText(l)
	l.Parent = parent
	return l
end

-- adJumpClear (issue 1321): real px from the screen's bottom to the top of Roblox's jump button, or nil when the
-- touch controls are not there to read.
local function jumpHeight(): number?
	local gui = Players.LocalPlayer and Players.LocalPlayer:FindFirstChild("PlayerGui")
	local touch = if gui then gui:FindFirstChild("TouchGui") else nil
	local frame = if touch then touch:FindFirstChild("TouchControlFrame") else nil
	local jump = if frame then frame:FindFirstChild("JumpButton") else nil
	if jump == nil or touch == nil or not jump:IsA("GuiObject") or not touch:IsA("GuiBase2d") then
		return nil
	end
	local button = jump :: GuiObject
	local screen = touch :: GuiBase2d
	return screen.AbsoluteSize.Y - button.AbsolutePosition.Y
end

-- Switch adInfoClear (issue 1293, Sync on 1250: on an iPhone 7 the round "i" covered the end of "SAVE 66%"). The words
-- are measured as drawn: when the "i"'s round face (as it sits without any shift) crosses the SAVE tag, the "i" moves
-- down until it clears the tag's bottom edge; with no crossing it goes back to its own place. Only the round face
-- counts: the button's tap area is larger and may overlap, a tap there still opens the breakdown, never a purchase.
StarterAd.INFO_FLAG = "adInfoClear"
local function overlaps(a0: number, a1: number, b0: number, b1: number): boolean
	return a0 < b1 and b0 < a1
end
function StarterAd.clearInfo()
	local p = parts
	if p == nil then
		return
	end
	local shift = 0
	local dot = p.info:FindFirstChild("Dot")
	if
		LiveFlags.isOn(StarterAd.INFO_FLAG)
		and p.info.Visible
		and p.tag.Visible
		and dot
		and dot:IsA("GuiObject")
	then
		local face = dot :: GuiObject
		local scale = math.max(p.scale.Scale, 0.01)
		local x0, w = face.AbsolutePosition.X, face.AbsoluteSize.X
		local y0 = face.AbsolutePosition.Y - infoShift * scale -- where the face sits unshifted
		local h = face.AbsoluteSize.Y
		local tx, tw = p.tag.AbsolutePosition.X, p.tag.AbsoluteSize.X
		local ty, th = p.tag.AbsolutePosition.Y, p.tag.AbsoluteSize.Y
		if overlaps(x0, x0 + w, tx, tx + tw) and overlaps(y0, y0 + h, ty, ty + th) then
			shift = (ty + th + 4 - y0) / scale
		end
	end
	if math.abs(shift - infoShift) > 0.5 then
		infoShift = shift
		p.info.Position = UDim2.new(1, -8, 0, infoBaseY + infoShift)
	end
end

-- Shrinks the card so it ends above BOTTOM_ROOM, or hides it when it would have to go under MIN_FIT (issue 857).
-- The card's own height in design px is its drawn height over the scale it is drawn at, so a new scale never feeds
-- back into the next measure.
local function fit()
	local p = parts
	if p == nil then
		return
	end
	local root = p.holder.Parent
	if root == nil or not root:IsA("GuiObject") then
		return
	end
	local scale, short = Kit.screenScale()
	local compact = short and LiveFlags.isOn(COMPACT_FLAG)
	local drawnAt = math.max(p.scale.Scale, 0.01)
	local hang = if StarterAd.floating() then 0 else CHIP_HANG -- starterFloat: no time chip under it
	local natural = p.card.AbsoluteSize.Y / drawnAt + hang
	if natural <= hang then
		return -- not laid out yet
	end
	local least = if compact
		then math.max(COMPACT_MIN_FIT, COMPACT_MIN_TAP / ((natural - hang) * scale))
		else MIN_FIT
	local bottom = root.AbsolutePosition.Y + root.AbsoluteSize.Y
	local clear = if UserInputService.TouchEnabled then BOTTOM_ROOM else BOTTOM_EDGE
	if StarterAd.floating() then
		clear += FLOAT_ROOM
	end
	local height = (bottom - root.AbsolutePosition.Y) / scale - clear
	local startTop = top()
	local k = math.min(1, (height - startTop) / natural)
	-- starterStay: nothing fits under the quest tracker, so the ad goes beside it, at the tracker's own height
	local goBeside = not compact
		and StarterViewRules.beside(k, MIN_FIT, QuestTracker.reserved(), stays(), beside)
	if compact then
		startTop = COMPACT_TOP
		k = math.min(1, (COMPACT_BOTTOM - COMPACT_TOP) / natural)
	elseif goBeside then
		startTop = TOP
		k = math.min(1, (height - startTop) / natural)
	end
	local moved = goBeside ~= beside or compact ~= topRow
	topRow = compact
	beside = goBeside
	local small = k < least
	if small ~= tooSmall then
		tooSmall = small
		p.holder.Visible = showing()
	end
	local want = scale * math.max(k, least)
	-- adJumpClear: a card that comes down into the jump button's zone moves left of it, never hides (issue 1321)
	local side = 0
	if
		not compact
		and UserInputService.TouchEnabled
		and LiveFlags.isOn(StarterViewRules.JUMP_FLAG)
	then
		local adBottom = root.AbsolutePosition.Y + startTop * scale + natural * want
		side = StarterViewRules.jumpSide(adBottom, bottom, StarterViewRules.jumpReach(jumpHeight()))
	end
	if side ~= jumpShift or moved then
		jumpShift = side
		place(p, scale)
	end
	-- a 1% step is not visible, and a smaller one let the floored text sizes flip it back and forth every frame
	if math.abs(p.scale.Scale - want) > 0.01 then
		p.scale.Scale = want
	end
	-- the "i" keeps a real 46 px tap area when the card is drawn small (a short phone, issue 857's shrink)
	local reach = math.max(MIN_REACH, math.ceil(REACH_REAL / math.max(want, 0.01)))
	p.info.Size = UDim2.fromOffset(reach, reach)
	StarterAd.clearInfo()
end

-- starterStack: the pile shows while the ad would, with the pack's price known.
local function redrawStack()
	local price = pack
	if
		not stackMode()
		or price == nil
		or not allOn()
		or GroupTile.wanted()
		or aside
		-- one thing at a time while Suds's card is where the pile would be; beside the 2x money it is clear of that card
		or (hush and not StarterStack.stacked())
	then
		StarterStack.show(nil)
		return
	end
	StarterStack.show({
		pieces = StarterStackRules.pile(LiveFlags.isOn),
		price = price,
		time = StarterStackRules.time(noteText, LiveFlags.isOn),
	})
end

local function redraw()
	local p = parts
	if p == nil then
		return
	end
	GroupTile.setRoom(not aside and not hush)
	unghost() -- starterStay: the true see-through amounts first; the end of this redraw draws the ghost again
	local tileNow = StarterAd.tiled()
	local coinTile = StarterAd.coinTiled()
	local coinTileNow = if coinTile then `{coinTile.key}:{coinTile.price}:{coinTile.icon}` else ""
	if tileNow ~= tileWas or coinTileNow ~= coinTileWas then
		tileWas = tileNow
		coinTileWas = coinTileNow
		for _, fn in tileListeners do
			task.spawn(fn)
		end
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	p.holder.Visible = showing()
	redrawStack()
	place(p, scale)
	local float = StarterAd.floating()
	local width = if float then s.floatWidth else s.width
	p.holder.Size = UDim2.fromOffset(width, 0)
	p.card.Size = UDim2.fromOffset(width, 0)

	local ribbonHeight = if float then s.ribbonText + 4 else s.ribbon -- starterFloat: just the outlined words
	p.ribbon.Size = UDim2.new(1, 0, 0, ribbonHeight)
	p.ribbon.TextSize = s.ribbonText

	local calm = StarterAd.calm()
	local offer = if coin.on then coin.offer else nil
	p.ribbon.Text = if offer then string.upper(offer.title) else "STARTER PACK"
	local strip = calm and offer == nil and LiveFlags.isOn(StarterAd.STRIP_FLAG)
	p.icons.Visible = strip or not calm
	p.icons.LayoutOrder = if calm then 3 else 2
	p.prices.LayoutOrder = if strip then 4 else 3
	p.hero.Visible = calm
	local heroSize = if float then s.float else s.hero
	p.hero.Size = UDim2.fromOffset(heroSize, heroSize)
	local heroName = StarterAd.heroIcon()
	-- starterPlain (issue 4190): no rays, no glow and nothing moving; Icons.draw picks Midas without his sparkles
	local plain = LiveFlags.isOn(StarterViewRules.PLAIN_FLAG)
	p.shadow.Visible = float and StarterViewRules.shadowed(plain)
	local heroKey = if plain then heroName .. " plain" else heroName
	if heroKey ~= heroDrawn then
		heroDrawn = heroKey
		local drawnHero = Icons.draw(heroName, p.picture)
		drawnHero.ZIndex = 3
	end
	local pet = StarterViewRules.rays(heroName, plain)
	p.rays.Visible = pet
	p.glow.Visible = StarterViewRules.glows(plain)
	-- starterStay: see-through over a counter card, the rays and the glow stand still
	local moving = pet and calm and p.holder.Visible and not ghost() and not Comfort.reducedMotion()
	local running: RBXScriptConnection? = shine
	if moving and not running then
		local started = os.clock()
		local glow, rays, holder, hero = p.glow, p.rays, p.holder, p.hero
		shine = RunService.Heartbeat:Connect(function()
			-- hidden or Reduced Motion turned on since: stop here, still, without waiting for a redraw (Review-QA on 1100)
			if not holder.Visible or not hero.Visible or ghost() or Comfort.reducedMotion() then
				local stop = shine
				shine = nil
				if stop then
					stop:Disconnect()
				end
				rays.Rotation = 0
				glow.BackgroundTransparency = GLOW_STILL
				glow.Size = UDim2.fromScale(1.1, 1.1)
				return
			end
			local t = os.clock() - started
			rays.Rotation = (t * RAY_TURN) % 360
			local wave = math.sin(t * 2 * math.pi / PULSE_SECONDS)
			glow.BackgroundTransparency = GLOW_STILL + 0.15 * wave
			local grow = 1.1 + 0.06 * wave
			glow.Size = UDim2.fromScale(grow, grow)
		end)
	elseif not moving and running then
		shine = nil
		running:Disconnect()
	end
	if not moving then
		p.rays.Rotation = 0
		p.glow.BackgroundTransparency = GLOW_STILL
		p.glow.Size = UDim2.fromScale(1.1, 1.1)
	end
	p.info.Visible = calm
	infoBaseY = 6 + ribbonHeight + 8
	p.info.Position = UDim2.new(1, -8, 0, infoBaseY + infoShift) -- inside the card, under the ribbon's right end
	-- starterFloat: the SAVE tag hangs from just under the words by Midas's top-left, never over them (Sync on 1119)
	p.tag.AnchorPoint = if float then Vector2.new(0, 0) else Vector2.new(0, 0.5)
	p.tag.Position = if float
		then UDim2.fromOffset(-6, ribbonHeight + 2)
		else UDim2.fromOffset(-12, 0)
	-- starterFloat: the taps land on a still hit area over the whole ad, so a press never shrinks the price out from
	-- under the finger (the card's press scale pulled its bottom 12 px away and cancelled the tap, Sync on 1119)
	p.hit.Visible = float
	p.card.Active = not float
	p.card.Selectable = not float
	p.card.Interactable = true
	p.tint.Enabled = calm and not float
	p.card.BackgroundColor3 = if calm then Kit.WHITE else Kit.CREAM
	p.edge.Color = if calm then Kit.GOLD else Kit.line()
	-- starterFloat: no card, no ribbon pill; the words carry their own ink outline instead
	p.card.BackgroundTransparency = if float then 1 else 0
	p.card.AutoButtonColor = not float
	p.edge.Enabled = not float
	p.ribbon.BackgroundTransparency = if float then 1 else 0
	p.ribbonInk.Thickness = if float then 3 else 2
	for _, ink in p.inks do
		ink.Enabled = float
	end
	local inset = if float then 0 else 6
	p.pad.PaddingTop, p.pad.PaddingLeft, p.pad.PaddingRight =
		UDim.new(0, inset), UDim.new(0, inset), UDim.new(0, inset)
	p.pad.PaddingBottom = UDim.new(0, if float then 0 else 18)
	p.stack.Padding = UDim.new(0, if float then 2 else 6)

	-- the three things in the pack, redrawn only when they change
	local keys: { string } = {}
	for _, item in items do
		table.insert(keys, item.icon)
	end
	local same = #keys == #drawn
	for index, key in keys do
		same = same and drawn[index] == key
	end
	for index, box in p.boxes do
		local key = keys[index]
		box.Visible = key ~= nil
		local side = if strip then s.strip else s.icon
		box.Size = UDim2.fromOffset(side, side)
		if key and not same then
			for _, child in box:GetChildren() do
				if not child:IsA("UICorner") and not child:IsA("UIStroke") then
					child:Destroy()
				end
			end
			Icons.draw(key, box)
		end
	end
	drawn = keys
	local list = p.icons:FindFirstChildOfClass("UIListLayout") :: UIListLayout?
	if list then
		list.Padding = UDim.new(0, s.gap)
	end

	-- the struck total and the saving, only when every price is known and the pack saves
	local total, percent = StarterViewRules.saving(items, pack)
	local price = pack
	if offer then
		-- coinOffer: the pass's own prices, and no SAVE tag
		total, percent, price = offer.was, nil, offer.price
	elseif StarterViewRules.plain(LiveFlags.isOn) then
		-- (starterTriple, issue 2360) no struck sum of the parts and no SAVE tag: the pack's price only
		total, percent = nil, nil
	end
	p.was.Visible = total ~= nil
	p.was.Text = if total then tostring(total) else ""
	p.was.TextSize = s.was
	-- (starterFloat, Derek 2026-11-27: "with a red line through old price") floating, the old price and its line are
	-- true red with the ink edge; only the dark card keeps the pale pink
	local pale = calm and not StarterAd.floating()
	p.was.TextColor3 = if pale then DARK_RED else RED
	local strike = p.was:FindFirstChild("Strike") :: Frame?
	if strike then
		strike.BackgroundColor3 = if pale then DARK_RED else RED
	end
	p.now.Text = if price then `{price} Robux` else "See the pack"
	p.now.TextSize = s.price
	p.now.TextColor3 = if calm
		then (if price then DARK_GREEN else Kit.WHITE)
		elseif price then GREEN
		else Kit.INK
	p.tag.Visible = percent ~= nil
	p.tag.Text = if percent then `SAVE {percent}%` else ""
	p.tag.TextSize = s.tag

	-- starterCard: no clock on the card (Derek's plan answer, 1069), but the 20 minutes always show (starterTwenty)
	local clock = LiveFlags.isOn(StarterRules.TWENTY_FLAG) and not coin.on
	p.note.Visible = noteText ~= nil and (clock or not calm)
	p.note.Text = noteText or ""
	-- on the one-picture card the time is the last line under the price, so the card is measured with it
	local under = clock and calm
	p.note.LayoutOrder = 9
	local noteHome: Instance = if under then p.card else p.holder
	if p.note.Parent ~= noteHome then
		p.note.Parent = noteHome
	end
	p.card:SetAttribute(
		"Says",
		if offer
			then CoinOfferRules.says(offer)
			elseif
				total
				and percent
				and pack
			then `Starter Pack: {pack} Robux instead of {total}, save {percent} percent`
			else "Starter Pack"
	)
	p.info:SetAttribute(
		"Says",
		if offer then `{offer.title}: more about it` else "Starter Pack: what's inside"
	)
	p.hit:SetAttribute("Says", p.card:GetAttribute("Says"))
	fit()
	-- starterStay: over a counter card every piece is see-through and nothing on the ad takes a tap
	if ghost() and p.holder.Visible then
		p.hit.Visible = false
		p.info.Visible = false
		p.card.Active = false
		p.card.Selectable = false
		-- Review-QA on PR 1524: a button that is only not Active may still catch the touch before the world does;
		-- not Interactable is the sure way to let a tap on the cat or the counter card behind the ad through
		p.card.Interactable = false
		setGhost(p)
	end
end

function StarterAd.set(newItems: { StarterViewRules.Item }, newPack: number?)
	items, pack = newItems, newPack
	redraw()
end

-- coinOffer (issue 1807): `on` gives the spot to the coin offer, `offer` is what it shows (nil: nothing).
function StarterAd.setOffer(on: boolean, offer: CoinOfferRules.Offer?)
	coin.on, coin.offer = on, offer
	redraw()
end

-- coinOffer: buy(key) when the offer's card is tapped, info(key) when its "i" is.
function StarterAd.onOffer(buy: (key: string) -> (), info: (key: string) -> ())
	coin.buy, coin.info = buy, info
end

function StarterAd.setNote(text: string?)
	local p = parts
	-- (starterTwenty) the time changes every second: only its words, not the whole card
	local ticks = p ~= nil
		and text ~= nil
		and noteText ~= nil
		and LiveFlags.isOn(StarterRules.TWENTY_FLAG)
	noteText = text
	if p and ticks then
		p.note.Text = text or ""
		StarterStack.setTime(StarterStackRules.time(text, LiveFlags.isOn))
	else
		redraw()
	end
end

function StarterAd.setAside(on: boolean)
	if aside ~= on then
		aside = on
		redraw()
	end
end

-- starterClear: the screen boxes of the counter cards drawn now and their cats, in GUI space.
local function counterSpots(camera: Camera): { StarterViewRules.Box }
	local spots: { StarterViewRules.Box } = {}
	local inset = GuiService:GetGuiInset()
	local eye = camera.CFrame.Position
	for _, gui in CounterCard.live() do
		local adornee = gui.Adornee
		if gui.Enabled and adornee and adornee:IsA("BasePart") then
			local cat = (adornee :: BasePart).Position
			if (cat - eye).Magnitude <= gui.MaxDistance then
				local top = camera:WorldToViewportPoint(cat + gui.StudsOffsetWorldSpace)
				local low = camera:WorldToViewportPoint(cat)
				if top.Z > 0 and low.Z > 0 then
					local size = gui.AbsoluteSize
					if size.X <= 0 then
						size = Vector2.new(gui.Size.X.Offset, gui.Size.Y.Offset)
					end
					table.insert(
						spots,
						StarterViewRules.spotBox(
							Vector2.new(top.X, top.Y) - inset,
							Vector2.new(low.X, low.Y) - inset,
							size
						)
					)
				end
			end
		end
	end
	return spots
end

-- starterClear: one check of whether the ad would cover a counter card, and the ad aside or back to match.
local function checkClear()
	local p = parts
	if p == nil then
		return
	end
	local want = false
	local camera = Workspace.CurrentCamera
	-- hudCompact: in the top row it is over the back wall, so it never fades and stays tappable. starterSolid: it
	-- never fades anywhere (issue 1578)
	local yields = StarterViewRules.yields(
		LiveFlags.isOn(StarterViewRules.CLEAR_FLAG),
		LiveFlags.isOn(StarterViewRules.SOLID_FLAG),
		topRow
	)
	if
		yields
		and camera
		and allOn()
		and not stackMode()
		and not tileMode()
		and not coinTileMode()
		and not aside
		and not tooSmall
		and not (hush and StarterAd.floating())
	then
		if p.holder.Visible then
			local at, size = p.holder.AbsolutePosition, p.holder.AbsoluteSize
			adBox = { x0 = at.X, y0 = at.Y, x1 = at.X + size.X, y1 = at.Y + size.Y }
		end
		local box = adBox
		local now = os.clock()
		if
			box
			and StarterViewRules.covers(box, counterSpots(camera), StarterViewRules.CLEAR_MARGIN)
		then
			lastCover = now
		end
		want = StarterViewRules.aside(false, lastCover, now)
	else
		lastCover = nil
	end
	if pinned ~= nil then
		want = pinned
			and not LiveFlags.isOn(StarterViewRules.SOLID_FLAG)
			and not stackMode()
			and allOn()
			and not aside
			and not tooSmall
			and not topRow
	end
	if want ~= covering then
		covering = want
		redraw()
	end
end

-- Hides the ad while Suds's help bubble is up on a short screen, where the bubble's X came down beside the ad's
-- price on an iPhone 7 and a tap meant for the X could land on a purchase (Sync on 1125). One thing at a time. Only
-- with starterFloat, where Sync measured it (rule 16: the switch off leaves the ad as it was).
function StarterAd.setHush(on: boolean)
	if hush ~= on then
		hush = on
		-- starterClear: check the counter before the ad comes back, so it does not show for a frame over a card
		-- and step aside on the next check (a 0.11 s blink on an iPhone 7, Sync's smoke on e4bc0f9, issue 1183)
		if not on then
			checkClear()
		end
		redraw()
	end
end

-- For the UI gate, which has no counter and no camera: true is a counter card under the ad from now on, false is a
-- clear view, nil hands the answer back to the counter check. The game never calls it.
function StarterAd.setCover(on: boolean?)
	pinned = on
	checkClear()
end

function StarterAd.button(): TextButton?
	if stackMode() then
		return StarterStack.button()
	end
	local p = parts
	return if p then p.card else nil
end

function StarterAd.shown(): boolean
	local p = parts
	return (p ~= nil and p.holder.Visible) or StarterStack.card() ~= nil
end

-- The ad's card and its SAVE tag (which sticks out past the card's left) while they show, so a notice card can sit
-- clear of them (ToastCard, issue 925).
function StarterAd.boxes(): { GuiObject }
	local group = GroupTile.box()
	if group then
		return { group } -- (groupAsk) it stands in the ad's place
	end
	local pile = StarterStack.card()
	if pile then
		return { pile } -- (starterStack) so does the pile
	end
	local p = parts
	if p == nil or not p.holder.Visible then
		return {}
	end
	return { p.card, p.tag }
end

function StarterAd.build(root: Instance, open: () -> ())
	-- the holder carries the screen scale; the card inside keeps its own UIScale free for the attention bob
	local holder = Instance.new("Frame")
	holder.Name = "StarterAd"
	TextRoom.hold(holder) -- (bigTextTrue)
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(1, 0)
	holder.AutomaticSize = Enum.AutomaticSize.Y
	holder.Visible = false
	local scale = Instance.new("UIScale")
	scale.Name = "HudScale"
	scale.Parent = holder

	local card = Instance.new("TextButton")
	card.Name = "Card"
	card.Text = ""
	card.AutoButtonColor = true
	card.BackgroundColor3 = Kit.CREAM
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.Selectable = true
	Kit.corner(card, UDim.new(0, 18))
	local edge = Kit.stroke(card, 4)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	-- starterCard: the dark plum fill (the card's white background through this gradient)
	local tint = Instance.new("UIGradient")
	tint.Name = "Dark"
	tint.Rotation = 90
	tint.Color = ColorSequence.new(DARK_TOP, DARK_BOTTOM)
	tint.Enabled = false
	tint.Parent = card
	local stack = Instance.new("UIListLayout")
	stack.FillDirection = Enum.FillDirection.Vertical
	stack.HorizontalAlignment = Enum.HorizontalAlignment.Center
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.Padding = UDim.new(0, 6)
	stack.Parent = card
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingLeft, pad.PaddingRight =
		UDim.new(0, 6), UDim.new(0, 6), UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 18) -- room for the time chip on the bottom edge
	pad.Parent = card

	-- the ribbon across the top
	local ribbon = Instance.new("TextLabel")
	ribbon.Name = "Ribbon"
	ribbon.LayoutOrder = 1
	ribbon.BackgroundColor3 = Kit.WHITE
	ribbon.Font = Kit.FONT
	ribbon.Text = "STARTER PACK"
	ribbon.TextColor3 = Kit.WHITE
	Kit.minText(ribbon)
	Kit.corner(ribbon, UDim.new(0, 14))
	local ribbonTint = Instance.new("UIGradient")
	ribbonTint.Rotation = 90
	ribbonTint.Color = ColorSequence.new(RIBBON_TOP, RIBBON_BOTTOM)
	ribbonTint.Parent = ribbon
	local ribbonInk = Kit.stroke(ribbon, 2)
	ribbonInk.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	ribbon.Parent = card

	-- the three things in the pack
	local icons = Instance.new("Frame")
	icons.Name = "Items"
	icons.LayoutOrder = 2
	icons.BackgroundTransparency = 1
	icons.AutomaticSize = Enum.AutomaticSize.XY
	icons.Size = UDim2.fromOffset(0, 0)
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Parent = icons
	icons.Parent = card
	local boxes: { Frame } = {}
	for index = 1, #StarterRules.CONTENTS do
		local box = Instance.new("Frame")
		box.Name = `Item{index}`
		box.LayoutOrder = index
		box.BackgroundTransparency = 1
		box.Parent = icons
		boxes[index] = box
	end

	-- starterCard: one big picture on a soft gold glow, in place of the three small ones
	local hero = Instance.new("Frame")
	hero.Name = "Hero"
	hero.LayoutOrder = 2
	hero.BackgroundTransparency = 1
	hero.Visible = false
	hero.Parent = card
	-- starterPet: gold rays behind the glow, each bar fading out at both ends
	local rays = Instance.new("Frame")
	rays.Name = "Rays"
	rays.BackgroundTransparency = 1
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.Size = UDim2.fromScale(1, 1)
	rays.Visible = false
	rays.ZIndex = 1
	rays.Parent = hero
	for index = 1, RAY_COUNT do
		local bar = Instance.new("Frame")
		bar.Name = `Ray{index}`
		bar.BorderSizePixel = 0
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(0.5, 0.5)
		bar.Size = UDim2.fromScale(1.4, 0.12)
		bar.Rotation = (index - 1) * 180 / RAY_COUNT
		bar.BackgroundColor3 = Kit.GOLD
		bar.BackgroundTransparency = 0.35
		bar.ZIndex = 1
		local fade = Instance.new("UIGradient")
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.4),
			NumberSequenceKeypoint.new(0.5, 0.2),
			NumberSequenceKeypoint.new(0.7, 0.4),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = bar
		bar.Parent = rays
	end
	-- starterFloat: a soft shadow under Midas, so he floats over the floor. Not with starterPlain: with the gold glow
	-- gone it read as a blank bar (issue 4294)
	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.BorderSizePixel = 0
	shadow.AnchorPoint = Vector2.new(0.5, 0.5)
	shadow.Position = UDim2.fromScale(0.5, 0.97)
	shadow.Size = UDim2.fromScale(0.5, 0.08)
	shadow.BackgroundColor3 = Kit.INK
	shadow.BackgroundTransparency = 0.86 -- soft: at 0.72 it read as a dark bar on the light floor (Derek, Sync on 1141)
	shadow.Visible = false
	shadow.ZIndex = 1
	Kit.corner(shadow, UDim.new(0.5, 0))
	shadow.Parent = hero
	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.Size = UDim2.fromScale(1.1, 1.1)
	glow.BackgroundColor3 = Kit.GOLD
	glow.BackgroundTransparency = GLOW_STILL
	glow.ZIndex = 2
	Kit.corner(glow, UDim.new(0.5, 0))
	glow.Parent = hero
	local picture = Instance.new("Frame")
	picture.Name = "Picture"
	picture.BackgroundTransparency = 1
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.Position = UDim2.fromScale(0.5, 0.5)
	picture.Size = UDim2.fromScale(0.86, 0.86)
	picture.ZIndex = 3
	picture.Parent = hero
	-- starterFloat: Midas dips a little around his middle while pressed
	local press = Instance.new("UIScale")
	press.Name = "Press"
	press.Parent = picture

	-- the struck shop total, then the pack's price
	local prices = Instance.new("Frame")
	prices.Name = "Prices"
	prices.LayoutOrder = 3
	prices.BackgroundTransparency = 1
	prices.AutomaticSize = Enum.AutomaticSize.XY
	prices.Size = UDim2.fromOffset(0, 0)
	local priceRow = Instance.new("UIListLayout")
	priceRow.FillDirection = Enum.FillDirection.Horizontal
	priceRow.VerticalAlignment = Enum.VerticalAlignment.Center
	priceRow.SortOrder = Enum.SortOrder.LayoutOrder
	priceRow.Padding = UDim.new(0, 8)
	priceRow.Parent = prices
	prices.Parent = card
	local was = label("Was", prices, 20, RED)
	was.LayoutOrder = 1
	was.RichText = false
	local strike = Instance.new("Frame")
	strike.Name = "Strike"
	strike.BorderSizePixel = 0
	strike.BackgroundColor3 = RED
	strike.AnchorPoint = Vector2.new(0.5, 0.5)
	strike.Position = UDim2.fromScale(0.5, 0.52)
	strike.Size = UDim2.new(1, 6, 0, 3)
	strike.Rotation = -12
	strike.Parent = was
	local now = label("Now", prices, 28, GREEN)
	now.LayoutOrder = 2
	-- starterFloat: ink outlines on the prices and the strike, so they read over the spa floor, the sky or a wall
	local inks: { UIStroke } = {}
	for _, piece in { was, now, strike } :: { GuiObject } do
		local ink = Instance.new("UIStroke")
		ink.Name = "FloatInk"
		ink.Color = Kit.INK
		ink.Thickness = if piece == (strike :: GuiObject) then 2 else 3
		ink.LineJoinMode = Enum.LineJoinMode.Round
		ink.ApplyStrokeMode = if piece == strike :: GuiObject
			then Enum.ApplyStrokeMode.Border
			else Enum.ApplyStrokeMode.Contextual
		ink.Enabled = false
		ink.Parent = piece
		table.insert(inks, ink)
	end

	-- the saving: a sunny tag on the card's top-left corner
	local tag = Instance.new("TextLabel")
	tag.Name = "Save"
	tag.AnchorPoint = Vector2.new(0, 0.5)
	tag.Position = UDim2.fromOffset(-12, 0)
	tag.AutomaticSize = Enum.AutomaticSize.XY
	tag.Size = UDim2.fromOffset(0, 0)
	tag.BackgroundColor3 = Kit.WHITE
	tag.Font = Kit.FONT
	tag.TextColor3 = Kit.GOLD_INK
	tag.ZIndex = 3
	Kit.minText(tag)
	Kit.corner(tag, UDim.new(0, 10))
	local tagTint = Instance.new("UIGradient")
	tagTint.Rotation = 90
	tagTint.Color = ColorSequence.new(TAG_TOP, TAG_BOTTOM)
	tagTint.Parent = tag
	local tagEdge = Kit.stroke(tag, 3)
	tagEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local tagPad = Instance.new("UIPadding")
	tagPad.PaddingLeft, tagPad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	tagPad.PaddingTop, tagPad.PaddingBottom = UDim.new(0, 2), UDim.new(0, 2)
	tagPad.Parent = tag
	tag.Parent = holder -- outside the card's list, on its top-left corner
	for _, property in { "AbsoluteSize", "AbsolutePosition" } do
		tag:GetPropertyChangedSignal(property):Connect(function()
			StarterAd.clearInfo() -- adInfoClear: the tag can move without changing size (starterFloat)
		end)
	end

	-- the time left: a calm white chip on the bottom edge (days, hours and minutes, never seconds)
	local note = Instance.new("TextLabel")
	note.Name = "Note"
	note.AnchorPoint = Vector2.new(0.5, 0.5)
	note.Position = UDim2.fromScale(0.5, 1)
	note.AutomaticSize = Enum.AutomaticSize.X
	note.Size = UDim2.fromOffset(0, 26)
	note.BackgroundColor3 = Kit.WHITE
	note.Font = Kit.FONT
	note.TextColor3 = Kit.INK
	note.TextSize = 19
	note.ZIndex = 3
	note.Visible = false
	Kit.minText(note)
	Kit.corner(note, UDim.new(0.5, 0))
	local noteEdge = Kit.stroke(note, 3)
	noteEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local notePad = Instance.new("UIPadding")
	notePad.PaddingLeft, notePad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	notePad.Parent = note
	note.Parent = holder

	-- starterCard: the round "i" in the top-right corner opens the breakdown; the rest of the card buys
	-- The tap area is the button itself (at least REACH_REAL real px, fit() sizes it), hanging from the card's top-right
	-- corner just under the ribbon so it never leaves the screen; the round "i" sits in its top-right corner.
	local info = Instance.new("TextButton")
	info.Name = "Info"
	info.Text = ""
	info.AutoButtonColor = false
	info.BackgroundTransparency = 1
	info.AnchorPoint = Vector2.new(1, 0)
	info.Size = UDim2.fromOffset(MIN_REACH, MIN_REACH)
	info.ZIndex = 4
	info.Visible = false
	info:SetAttribute("Says", "Starter Pack: what's inside")
	local dot = Instance.new("TextLabel")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(1, 0)
	dot.Position = UDim2.fromScale(1, 0)
	dot.Size = UDim2.fromOffset(INFO_SIZE, INFO_SIZE)
	dot.BackgroundColor3 = Kit.WHITE
	dot.Font = Kit.FONT
	dot.Text = "i"
	dot.TextColor3 = Kit.INK
	dot.TextSize = 24
	dot.ZIndex = 5
	Kit.corner(dot, UDim.new(0.5, 0))
	local infoEdge = Kit.stroke(dot, 3)
	infoEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	infoEdge.Color = Kit.GOLD
	dot.Parent = info
	info.Parent = holder
	Motion.press(info)
	info.Activated:Connect(function()
		if ghost() then
			return -- starterStay: see-through over a counter card, the ad takes no taps
		end
		if coin.on then
			local offer, fn = coin.offer, coin.info
			if offer and fn then
				fn(offer.key)
			end
			return
		end
		open()
	end)

	card.Parent = holder
	-- starterFloat: one still, see-through button over the whole ad takes the taps (the "i" stays above it)
	local hit = Instance.new("TextButton")
	hit.Name = "Hit"
	hit.Text = ""
	hit.AutoButtonColor = false
	hit.BackgroundTransparency = 1
	hit.Size = UDim2.fromScale(1, 1)
	hit.ZIndex = 3
	hit.Selectable = true
	hit.Visible = false
	hit.Parent = holder
	holder.Parent = root
	Motion.press(card)
	local function tapped(input: InputObject?)
		if ghost() then
			return -- starterStay: see-through over a counter card, a tap never opens a purchase
		end
		if LiveFlags.isOn(StarterAd.PAD_FLAG) and StarterAd.byPad(input) then
			-- padAdSafe: a controller's A only opens the window, where the price and what it gives are read first
			if coin.on then
				local offer, fn = coin.offer, coin.info
				if offer and fn then
					fn(offer.key)
				end
				return
			end
			open()
			return
		end
		if coin.on then
			local offer, fn = coin.offer, coin.buy
			if offer and fn then
				fn(offer.key)
			end
			return
		end
		if (StarterAd.calm() or stackMode()) and pack ~= nil and #buyHandlers > 0 then
			for _, fn in buyHandlers do
				fn()
			end
		else
			open() -- the price is not known yet: the window explains the pack instead
		end
	end
	StarterStack.build(root :: GuiObject, tapped, open)
	card.Activated:Connect(tapped)
	hit.Activated:Connect(tapped)
	-- padAdSafe: the ad buys with Robux, so no window's first pick and no gamepadSafeBuy check takes it for a plain button
	card:SetAttribute("RobuxBuy", true)
	hit:SetAttribute("RobuxBuy", true)
	local function dip(to: number)
		if to < 1 and Comfort.reducedMotion() then
			return
		end
		TweenService
			:Create(press, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Scale = to,
			})
			:Play()
	end
	local function pressing(input: InputObject): boolean
		local kind = input.UserInputType
		return kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1
	end
	hit.InputBegan:Connect(function(input: InputObject)
		if pressing(input) then
			dip(0.92)
		end
	end)
	hit.InputEnded:Connect(function(input: InputObject)
		if pressing(input) then
			dip(1)
		end
	end)

	parts = {
		holder = holder,
		scale = scale,
		card = card,
		ribbon = ribbon,
		icons = icons,
		boxes = boxes,
		prices = prices,
		was = was,
		now = now,
		tag = tag,
		note = note,
		hero = hero,
		glow = glow,
		rays = rays,
		picture = picture,
		info = info,
		tint = tint,
		edge = edge,
		ribbonInk = ribbonInk,
		pad = pad,
		stack = stack,
		shadow = shadow,
		inks = inks,
		hit = hit,
		press = press,
	}
	for _, name in FLAGS do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. name)
			:Connect(redraw)
	end
	for _, name in
		{
			StarterAd.CARD_FLAG,
			StarterAd.FLOAT_FLAG,
			StarterViewRules.PET_FLAG,
			StarterViewRules.PLAIN_FLAG, -- starterPlain: a flip takes the rays, glow and sparkles away at once
			StarterRules.BUILDER_FLAG,
			StarterRules.TRIPLE_FLAG, -- starterTriple: 3x Coins in the pack, the plain worth line
			BuilderGoneRules.FLAG, -- builderGone: the Extra Worker in the pack
			BuilderGoneRules.NEEDS,
			StarterRules.TWENTY_FLAG, -- starterTwenty: the time under the price
			StarterAd.STRIP_FLAG, -- starterStrip: a flip redraws the card at once
			StarterStackRules.FLAG, -- starterStack: a flip swaps the card and the pile at once
			StarterStackRules.SMALL_FLAG, -- offerSmall: a flip resizes the pile at once
			StarterStackRules.TITLE_FLAG, -- starterTitle: a flip puts the name over the pile at once
			StarterAd.INFO_FLAG, -- adInfoClear: off puts the "i" back at once
			StarterViewRules.JUMP_FLAG, -- adJumpClear: a flip refits the card at once
			StarterAd.STAY_FLAG, -- starterStay: a flip shows or hides it at once
			COMPACT_FLAG, -- hudCompact: a flip refits the card at once
			StarterViewRules.TILE_FLAG, -- starterTile: a flip hides the ad or brings it back at once
			"hudQuick", -- starterTile needs the quick menu
			OfferBesideRules.FLAG, -- offerBeside: a flip hides a tablet's ad or brings it back at once
			CoinOfferRules.TILE_FLAG, -- coinOfferTile: a flip hides the offer's card or brings it back at once
			COIN_BUTTON_FLAG, -- coinOfferTile needs the quick menu's coin boost button
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. name)
			:Connect(redraw)
	end
	-- starterSolid: a flip makes a faded ad solid at once, without waiting for the next counter check
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. StarterViewRules.SOLID_FLAG)
		:Connect(checkClear)
	Players.LocalPlayer:GetAttributeChangedSignal(StarterRules.ENDS_ATTRIBUTE):Connect(redraw)
	QuestTracker.onChanged(redraw)
	GroupTile.build(root :: GuiObject)
	GroupTile.onChanged(redraw)
	Players.LocalPlayer.AttributeChanged:Connect(function(name: string)
		if string.sub(name, 1, #Passes.ATTRIBUTE_PREFIX) == Passes.ATTRIBUTE_PREFIX then
			redraw() -- a pass of the pack bought on its own, or granted by the pack
		end
	end)
	card:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit) -- the pictures and prices settle after a redraw
	-- starterClear: a few checks a second, only while the switch is on
	local since = 0
	RunService.Heartbeat:Connect(function(dt: number)
		since += dt
		if since >= StarterViewRules.CLEAR_EVERY then
			since = 0
			if covering or LiveFlags.isOn(StarterViewRules.CLEAR_FLAG) then
				checkClear()
			end
			-- in the top row the card stands left of the coin pill and the friend chip, whose widths change
			local p = parts
			if p and topRow and p.holder.Visible then
				place(p, (Kit.screenScale()))
			end
		end
	end)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	redraw()
end

return StarterAd
