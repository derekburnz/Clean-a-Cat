--!strict
-- Kit: the shared look of the game's screens (Design-Agent's ui-screens kit.css), so every screen draws the same
-- outline, corner and outlined words, and scales the same way.
--
--   Kit.INK, Kit.WHITE, Kit.CREAM, Kit.FONT   the palette and the one display font (Fredoka One)
--   Kit.RARITY[rarity]                          a rarity's colour (Common grey to Legendary gold, Special ruby)
--   Kit.screenScale()                           (scale, short): design pixels on a 1280 x 720 canvas scale like the
--                                               asset library's Scale.luau, clamp(min(w / 1280, h / 720), 0.75, 1.3);
--                                               short is a screen under 560 design pixels tall (a phone held sideways)
--   Kit.screenWidth(scale, layer?)              the screen's width in design pixels; with the window's layer, only its
--                                               room between a phone's notch strips
--   Kit.tapSize(size)                           size, or more where it would be drawn under 44 real px (the least tap)
--   Kit.corner(parent, radius)                  a UICorner
--   Kit.stroke(parent, thickness)               an ink UIStroke
--   Kit.outlined(name, parent)                  white words with an ink outline and no box (the screens' .outlined)
--   Kit.minText(label)                          the 14 real px floor at the smallest scale
--   Kit.line()                                  the edge of a card or row inside a window: the pale LINE, or with the
--                                               switch menuContrast a lilac that stands 3 to 1 against the window
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local Kit = {}

Kit.FONT = Enum.Font.FredokaOne
-- The body font of Design-Agent's drafts (--font-body): Nunito, bold. Headings, names and numbers use Kit.FONT. Set
-- it as a label's FontFace (Nunito's bold weight has no Enum.Font of its own).
Kit.BODY_FACE = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Bold)
Kit.INK = Color3.fromHex("45226B")
Kit.INK_SOFT = Color3.fromHex("6C4F86")
Kit.WHITE = Color3.new(1, 1, 1)
Kit.CREAM = Color3.fromHex("FFF6EC")
Kit.LINE = Color3.fromHex("ECDCCA")
-- The card edge with menuContrast (issue 928, the owner on 2026-11-26: "fix the contrast with the background for a lot
-- of the menus so its easier to differentiate"): 3.4 to 1 on white, 3.2 to 1 on cream (WCAG's 3 to 1 for a shape's
-- edge); LINE was 1.3 to 1, so white rows melted into the cream window.
Kit.LINE_STRONG = Color3.fromHex("9A7FBA")
Kit.CONTRAST_FLAG = "menuContrast"

function Kit.line(): Color3
	return if LiveFlags.isOn(Kit.CONTRAST_FLAG) then Kit.LINE_STRONG else Kit.LINE
end
-- The green of a "done" tick on the HUD. The light one is 2.5 to 1 on the done pip's pale green and 2.8 on cream,
-- under the 3 to 1 a mark needs; with the switch hudRead it is the deeper green the windows' ticks already take with
-- menuContrast3 (4.5 and 5.0 to 1, issue 1462).
Kit.TICK = Color3.fromHex("3FA868")
Kit.TICK_STRONG = Color3.fromHex("1E7A45")
Kit.HUD_READ_FLAG = "hudRead"
function Kit.tick(): Color3
	return if LiveFlags.isOn(Kit.HUD_READ_FLAG) then Kit.TICK_STRONG else Kit.TICK
end
Kit.GOLD = Color3.fromHex("FFC94D")
Kit.GOLD_INK = Color3.fromHex("8F5A00")
Kit.GOLD_TEXT = Color3.fromHex("FFE98F")

Kit.RARITY = {
	Common = Color3.fromHex("8E97B2"),
	Uncommon = Color3.fromHex("5FC98B"),
	Rare = Color3.fromHex("5FA8FF"),
	Epic = Color3.fromHex("C07CFF"),
	Legendary = Color3.fromHex("FFC94D"),
	Special = Color3.fromHex("8F62F0"), -- special visitors' cats, set below
} :: { [string]: Color3 }

-- (switch specialRuby, issue 5219, Derek 2026-12-29: "make the coloring for special not look so close to epic its hard
-- to tell") Special is a ruby red. The lilac it was sat next to Epic's purple for every eye, colour blind or not; the
-- ruby is more than twice as far from it. A screen reads Kit.RARITY as it draws, so it follows the switch.
Kit.RUBY_FLAG = "specialRuby"
Kit.SPECIAL_LILAC = Kit.RARITY.Special
Kit.SPECIAL_RUBY = Color3.fromHex("E62E5C")
local function paintSpecial()
	Kit.RARITY.Special = if LiveFlags.isOn(Kit.RUBY_FLAG)
		then Kit.SPECIAL_RUBY
		else Kit.SPECIAL_LILAC
end
paintSpecial()
ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. Kit.RUBY_FLAG)
	:Connect(paintSpecial)

-- A rarity's outline where it should read by more than hue: Special has a gold rim round its colour (style guide), so it
-- never looks like Epic. Other rarities keep the caller's own outline.
Kit.RARITY_RIM = {
	Special = Kit.GOLD,
} :: { [string]: Color3 }

-- Sets the chip's or card's UIStroke to the rarity's rim, or back to `default`.
function Kit.rim(holder: Instance, rarity: string?, default: Color3)
	local edge = holder:FindFirstChildOfClass("UIStroke") :: UIStroke?
	if edge then
		edge.Color = (if rarity then Kit.RARITY_RIM[rarity] else nil) or default
	end
end

-- The colour of an outline that is the only sign of the rarity (a card's edge, not a filled pill's rim). Special's gold
-- rim alone reads as Legendary, so with specialRuby it is the ruby itself.
function Kit.rarityEdge(rarity: string): Color3?
	if LiveFlags.isOn(Kit.RUBY_FLAG) then
		return Kit.RARITY[rarity]
	end
	return Kit.RARITY_RIM[rarity] or Kit.RARITY[rarity]
end

local DESIGN = Vector2.new(1280, 720)
local SCALE_MIN, SCALE_MAX = 0.75, 1.3
Kit.SCALE_MIN = SCALE_MIN -- below it the 14 px text floor no longer holds
local SHORT_BELOW = 560 -- design pixels of height
-- design pixels of height: below it the screen is very short (a small Android phone such as a Galaxy A06 in
-- landscape, 338 real px under the top bar at the 0.75 floor), and the tallest windows drop a line (issue 988)
local TINY_BELOW = 470
local MIN_TEXT = 19 -- design pixels: 14 real px at the smallest scale (0.75), the screens' floor
Kit.MIN_TEXT = MIN_TEXT
local MIN_TAP = 44 -- real px: the least height and width of a button

-- The screen scale, whether the screen is short, and whether it is very short (TINY_BELOW).
function Kit.screenScale(): (number, boolean, boolean)
	local camera = Workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else DESIGN
	local scale = math.clamp(math.min(size.X / DESIGN.X, size.Y / DESIGN.Y), SCALE_MIN, SCALE_MAX)
	return scale, size.Y / scale < SHORT_BELOW, size.Y / scale < TINY_BELOW
end

-- The screen's width in design px at `scale`, before a window takes its margin off. With `layer`, the window's own
-- (its room inside the safe area), it is never wider than that: a notch phone held sideways keeps a strip at each side
-- out of it (issue 2275). A window whose width grows with what it holds passes it; one of a set width fits without.
function Kit.screenWidth(scale: number, layer: GuiObject?): number
	local camera = Workspace.CurrentCamera
	local width = if camera then camera.ViewportSize.X else DESIGN.X
	local room = if layer then layer.AbsoluteSize.X else 0
	if room > 0 then
		width = math.min(width, room)
	end
	return width / scale
end

-- `size`, or more where the screen's scale would draw it under MIN_TAP: a button stays an easy tap on every screen.
function Kit.tapSize(size: number): number
	return math.max(size, math.ceil(MIN_TAP / Kit.screenScale()))
end

Comfort.screenScale = function(): number
	return (Kit.screenScale())
end

function Kit.corner(parent: Instance, radius: UDim)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius
	c.Parent = parent
end

function Kit.stroke(parent: Instance, thickness: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = Kit.INK
	s.Thickness = thickness
	s.Parent = parent
	return s
end

-- Kit.minText's floor in screen px, as Roblox counts a UITextSizeConstraint (measured, issue 4512). MIN_TEXT is in
-- design px, so a phone drew every small word a third too large for the room its screen was laid out with, and ran it
-- over its neighbours. (switch textFloorTrue, issue 4517) At the screen's scale: 14 px on a phone, 19 in a 1280 x 720 window, 25 at 1920 x 1080.
Kit.FLOOR_FLAG = "textFloorTrue"
function Kit.floorPx(): number
	if not LiveFlags.isOn(Kit.FLOOR_FLAG) then
		return MIN_TEXT
	end
	return math.max(1, math.floor(MIN_TEXT * Kit.screenScale() + 0.5))
end

-- The floors Kit.minText made and the size each was given: they follow the screen's size and the switch, but for one
-- its window has changed since.
local floors: { [UITextSizeConstraint]: number } = {} -- one goes when its constraint is destroyed
local floorsHeard = false

local function floorAgain()
	local px = Kit.floorPx()
	local moved = false
	for floor, was in floors do
		if was ~= px and floor.MinTextSize == was then
			floor.MinTextSize = px
			floors[floor] = px
			moved = true
		end
	end
	if moved then
		Comfort.floorChanged() -- the copies TextInk lays on such words hold a floor of their own
	end
end

local function hearFloors()
	floorsHeard = true
	local seen: RBXScriptConnection? = nil
	local function camera()
		if seen then
			seen:Disconnect()
		end
		local now = Workspace.CurrentCamera
		seen = if now then now:GetPropertyChangedSignal("ViewportSize"):Connect(floorAgain) else nil
		floorAgain()
	end
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(camera)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. Kit.FLOOR_FLAG)
		:Connect(floorAgain)
	camera()
end

function Kit.minText(label: TextLabel | TextButton)
	if not floorsHeard then
		hearFloors()
	end
	local floor = Instance.new("UITextSizeConstraint")
	local px = Kit.floorPx()
	floor.MinTextSize = px
	floor.MaxTextSize = 100
	floors[floor] = px
	floor.Destroying:Connect(function()
		floors[floor] = nil
	end)
	floor.Parent = label
end

-- A one-line name in a box of fixed width: it draws at `size` when it fits and shrinks as far as the text floor when it
-- does not (#262). TextWrapped stays on: TextScaled only works on wrapped text, and turning TextWrapped off turns it
-- off, so the words stood at full size and were cut ("Legendary King..." on the Daily page, issue 4861). Words too long
-- at the floor lose their last word with no "..."; the UI gate's `cut` check fails those. Call it on every redraw, as
-- the screen's scale can change.
-- TextScaled text keeps to its box when the player picks a larger text size, so a long name never spills its card.
-- TextScaled works in screen pixels: a UIScale does not scale a UITextSizeConstraint, so its sizes take the screen
-- scale here (a floor of 19 under a 0.75 scale would draw 19 px text, too big for the box, on an iPhone 14).
Kit.FIT_SIZE = "FitSize" -- (phoneFill) a label's attribute: the design size it was last shrunk to fit from
-- (switch phoneFill, issue 3239) Set by UI/Window: how many times larger than the screen's scale `label`'s window
-- is drawn (a small window grown to fill a phone), nil for any other label.
Kit.grownBy = nil :: ((label: Instance) -> number?)?

function Kit.shrinkToFit(label: TextLabel, size: number)
	local scale = Kit.screenScale()
	local most = scale
	local grownBy = Kit.grownBy
	local times = if grownBy then grownBy(label) else nil
	if times then
		-- in a window drawn larger the box is larger too: the words may be as large; the floor stays where it is
		most = scale * times
		label:SetAttribute(Kit.FIT_SIZE, size)
	end
	local found = label:FindFirstChildOfClass("UITextSizeConstraint")
	local limit: UITextSizeConstraint = if found
		then found :: UITextSizeConstraint
		else Instance.new("UITextSizeConstraint")
	limit.Parent = label
	limit.MinTextSize = MIN_TEXT * scale
	limit.MaxTextSize = math.max(size, MIN_TEXT) * most
	label.TextSize = size
	label.AutomaticSize = Enum.AutomaticSize.None -- a box that grows with its words gives them nothing to shrink to
	label.TextScaled = true
	label.TextWrapped = true
	label.TextTruncate = Enum.TextTruncate.None
end

-- Kit.minText's floor as drawn, in design px under the screen's scale: it is in screen px (measured, issue 4512).
function Kit.floorSize(): number
	return Kit.floorPx() / math.max(Kit.screenScale(), 0.01)
end

-- How tall Kit.outlined words of TextSize `size` draw, in design px: with the switch textSizeFit (issue 2982) grown by
-- the player's Roblox text size and held at Kit.minText's floor, as Roblox draws them; `size` while it is off. For a
-- pill or box sized around such words.
function Kit.drawnSize(size: number): number
	if not LiveFlags.isOn(Comfort.TEXT_SIZE_FLAG) then
		return size
	end
	local added = Comfort.textAdded()
	if added > 0 then
		-- (bigTextTrue, issue 4512) as measured: so many screen px more, and the floor is in screen px too
		return math.max(size + added, Kit.floorSize())
	end
	return math.max(size * Comfort.textScale(), MIN_TEXT)
end

-- The TextSize that draws words `drawn` design px tall at the player's text size, under a UIScale of `uiScale` (nil:
-- the screen's). `drawn` while textSizeFit is off. Roblox adds px (bigTextTrue), so it cannot draw words smaller than
-- what it adds: 15 screen px at Largest.
function Kit.sized(drawn: number, uiScale: number?): number
	local added = Comfort.textAdded(uiScale)
	return if added > 0 then math.max(1, drawn - added) else drawn / Comfort.textScale()
end

-- The design px Kit.outlined words of TextSize `size` draw taller than `size` (0 while textSizeFit is off): the room a
-- pill adds to its height and its round ends.
function Kit.textGrow(size: number): number
	return math.max(0, math.ceil(Kit.drawnSize(size) - size - 1e-6))
end

-- The TextSize for words of design size `size` in a round pill `height` design px tall with an `outline` in design px
-- (nil: TextInk's 0.2 of the words' size, as words on a pale pill get it)
-- (textSizeFit, issue 2982): they grow with the player's Roblox text size as far as the pill's round ends hold their
-- capitals and outline with 2 px to spare (the UI gate's pillfit), never smaller than `size` draws today. `size`
-- while the switch is off. For a pill whose height is set by its row (a window's band, a chip row).
local CAP_HEIGHT = 0.72 -- a capital's height as a share of the text size (the UI gate's capHeight)
local PILL_MARGIN = 2
function Kit.pillText(size: number, height: number, outline: number?, uiScale: number?): number
	local scale = Comfort.textScale(size, uiScale)
	if scale <= 1 then
		return size
	end
	local most = if outline
		then (height / 2 - PILL_MARGIN - outline) * 2 / CAP_HEIGHT
		else (height / 2 - PILL_MARGIN) / (CAP_HEIGHT / 2 + 0.2)
	return Kit.sized(math.max(size, math.floor(math.min(size * scale, most))), uiScale)
end

-- The TextSize that draws words at `size` whatever the player's text size (textSizeFit): for a small plate over a
-- picture that must not hide more of it (the UI gate's coverpic). `size` while the switch is off.
function Kit.keepText(size: number, uiScale: number?): number
	return Kit.sized(size, uiScale)
end

-- (bigTextTrue, issue 4512) Holds `label` at design size `size` with Roblox's bigger text, under the text floor too:
-- for a count or a word in a dot or sticker whose room is set. Such words cannot be held by their TextSize alone, as
-- Roblox adds more px than they are tall. Nothing at the normal text size or with the switch off.
Kit.KEPT_SMALL = "KeptSmall" -- the attribute of a label held so, and the name of a constraint made for it
-- (issue 4673) The labels held so and what they were given: a piece that is built once (a window's tab, the Index's
-- legend, a controller key) is held anew when the player picks another text size, with no redraw of its own.
type Small = { size: number, uiScale: number?, kept: number } -- kept: what Kit.keepText gives for `size` now
local smalls: { [TextLabel | TextButton]: Small } = {} -- one goes when it is destroyed
local smallsHeard = false
local function holdSmall(label: TextLabel | TextButton, size: number, uiScale: number?)
	local bigger = Comfort.textAdded(uiScale) > 0
	if not bigger and label:GetAttribute(Kit.KEPT_SMALL) == nil then
		return
	end
	local limit = label:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint?
	if not bigger then
		-- the player went back to the normal text size
		if limit and limit.Name == Kit.KEPT_SMALL then
			limit:Destroy()
		elseif limit then
			limit.MinTextSize = Kit.floorPx()
			limit.MaxTextSize = 100
		end
		label:SetAttribute(Kit.KEPT_SMALL, nil) -- last: UI/ButtonInk copies the constraint when this changes
		return
	end
	if limit == nil then
		local made = Instance.new("UITextSizeConstraint")
		made.Name = Kit.KEPT_SMALL
		made.Parent = label
		limit = made
	end
	local held = limit :: UITextSizeConstraint
	held.MinTextSize = 1
	held.MaxTextSize = math.max(1, math.floor(size * (uiScale or (Kit.screenScale())) + 0.5))
	label:SetAttribute(Kit.KEPT_SMALL, true)
end

function Kit.keepSmall(label: TextLabel | TextButton, size: number, uiScale: number?)
	if LiveFlags.isOn(Comfort.TRUE_FLAG) then
		if not smallsHeard then
			smallsHeard = true
			Comfort.onTextScaleChanged(function()
				for each, given in smalls do
					local kept = Kit.keepText(given.size, given.uiScale)
					if given.kept ~= given.size and math.abs(each.TextSize - given.kept) < 0.01 then
						(each :: TextLabel).TextSize = kept -- it was made smaller for the text size before
					end
					given.kept = kept
					holdSmall(each, given.size, given.uiScale)
				end
			end)
		end
		if smalls[label] == nil then
			label.Destroying:Connect(function()
				smalls[label] = nil
			end)
		end
		smalls[label] = { size = size, uiScale = uiScale, kept = Kit.keepText(size, uiScale) }
	end
	holdSmall(label, size, uiScale)
end

-- The TextSize for one line of `text` at design size `size` that must keep within `room` design px across (a pill or
-- a row that cannot grow, issue 3056): the words grow with the player's text size as far as the room holds, never
-- smaller than `size` draws with the switch off. `size` while textSizeFit is off.
function Kit.fitWide(text: string, size: number, room: number): number
	local scale = Comfort.textScale(size)
	if scale <= 1 then
		return size
	end
	local wide = TextService:GetTextSize(text, size, Kit.FONT, Vector2.new(10000, 1000)).X
	if wide <= 0 then
		return size
	end
	return Kit.sized(math.max(size, math.min(size * scale, size * room / wide)))
end

function Kit.outlined(name: string, parent: Instance): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Text = "" -- Roblox writes "Label" on one nobody writes on
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.WHITE
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.Size = UDim2.fromOffset(0, 0)
	Kit.stroke(label, 3)
	Kit.minText(label)
	label.Parent = parent
	return label
end

local CHIP_TEXT = 19 -- design px: the floor, so the words never shrink
local CHIP_PAD = 9 -- design px each side inside the pill
local CHIP_PAD_TIGHT = 3 -- when the room is short
local CHIP_OUTLINE = 3 -- the words' own ink outline (Kit.outlined), each side
local CHIP_SLACK = 6 -- design px for the font's own side bearings (4 left "Uncommon" 1 px past its pill on an iPhone 13)

-- The rarity pill's width in design px: its words as drawn, their outline and the padding. Issue 609: an automatic
-- width left out the outline, so "Uncommon" ran 7 px past its pill on a phone.
-- Switch chipFit (issue 1586, Derek 2026-12-03: "text sticks out of bubbles a little bit like U in uncommon"): the
-- pill's words get a thinner outline, a little more room each side and a pill tall enough for the words and their
-- outline, so no letter's outline reaches the pill's rim.
Kit.CHIP_FIT_FLAG = "chipFit"
local CHIP_FIT_OUTLINE = 2 -- the words' outline with chipFit
local CHIP_FIT_SLACK = 8 -- design px more room across with chipFit
local CHIP_FIT_TALL = 8 -- design px over the words' size: their outline above and below and a little air

-- (bigTextTrue, issue 4512) How tall the pill's words draw, in design px: on a phone they keep CHIP_TEXT with Roblox's
-- bigger text (Kit.keepSmall), as a card there has no room for a wider or taller pill.
local function chipDrawn(): number
	if Comfort.textAdded() <= 0 then
		return Kit.drawnSize(CHIP_TEXT)
	end
	local _, short = Kit.screenScale()
	return if short then CHIP_TEXT else Kit.drawnSize(CHIP_TEXT)
end

local function chipGrow(): number
	return math.max(0, math.ceil(chipDrawn() - CHIP_TEXT - 1e-6))
end

-- How many design px taller than usual a rarity pill is at the player's text size.
Kit.chipGrow = chipGrow

local function chipWords(rarity: string): number
	-- TextService does not know the player's text size: measured at the size drawn
	local size = if Comfort.textAdded() > 0 then chipDrawn() else CHIP_TEXT
	return math.ceil(TextService:GetTextSize(rarity, size, Kit.FONT, Vector2.new(10000, 1000)).X)
end

function Kit.chipWidth(rarity: string, room: number?): number
	local words = chipWords(rarity)
	local fit = LiveFlags.isOn(Kit.CHIP_FIT_FLAG)
	-- (textSizeFit, issue 2982) the round ends' room grows with the player's text size, as the words do
	local grow = chipGrow()
	local full = words
		+ grow
		+ 2 * (CHIP_PAD + CHIP_OUTLINE)
		+ CHIP_SLACK
		+ (if fit then CHIP_FIT_SLACK else 0)
	if room and full > room then
		local tight = words + grow + 2 * (CHIP_PAD_TIGHT + CHIP_OUTLINE) + CHIP_SLACK
		if tight > room and LiveFlags.isOn(Comfort.TEXT_SIZE_FLAG) then
			return room -- (textSizeFit) held to its room: the words shrink to fit instead (Kit.rarityChip)
		end
		return math.max(room, tight)
	end
	return full
end

-- (issue 3028) The rarity pill's tightest width in design px, its words at full size: what Kit.chipWidth packs to
-- when the room is short. Ask this, not chipWidth(rarity, 0), to know whether a pill fits at all: with textSizeFit
-- chipWidth returns the room itself (the words shrink into it), so a room of 0 read as a pill that always fits.
function Kit.chipTightWidth(rarity: string): number
	local words = chipWords(rarity)
	return words + chipGrow() + 2 * (CHIP_PAD_TIGHT + CHIP_OUTLINE) + CHIP_SLACK
end

-- Whether a rarity pill held to `room` must shrink its words (textSizeFit): even its tight width is wider than room.
local function chipSqueezed(rarity: string, room: number?): boolean
	if room == nil or not LiveFlags.isOn(Comfort.TEXT_SIZE_FLAG) then
		return false
	end
	local words = chipWords(rarity)
	return words + chipGrow() + 2 * (CHIP_PAD_TIGHT + CHIP_OUTLINE) + CHIP_SLACK > room
end

-- A rarity pill ("Uncommon" on green), sized by Kit.chipWidth to fit `room` design px when given.
function Kit.rarityChip(
	parent: Instance,
	rarity: string,
	height: number,
	order: number,
	room: number?
): Frame
	local c = Instance.new("Frame")
	c.Name = "Rarity"
	c.BorderSizePixel = 0
	c.LayoutOrder = order
	c.BackgroundColor3 = Kit.RARITY[rarity] or Kit.RARITY.Common
	local fit = LiveFlags.isOn(Kit.CHIP_FIT_FLAG)
	c.Size = UDim2.fromOffset(
		Kit.chipWidth(rarity, room),
		(if fit then math.max(height, CHIP_TEXT + CHIP_FIT_TALL) else height) + chipGrow()
	)
	Kit.corner(c, UDim.new(0.5, 0))
	Kit.stroke(c, 2)
	Kit.rim(c, rarity, Kit.INK)
	local label = Kit.outlined("Text", c)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(1, 1)
	label.TextSize = if Comfort.textAdded() > 0 then Kit.sized(chipDrawn()) else CHIP_TEXT
	if select(2, Kit.screenScale()) then
		Kit.keepSmall(label, CHIP_TEXT)
	end
	label.Text = rarity
	if chipSqueezed(rarity, room) then
		-- (textSizeFit, issue 2982) a pill held to its room: the words shrink inside its ends instead of the pill
		-- running past the room (a bigger Roblox text size grew "Uncommon" past a Queue card's edge)
		local inside = 2 * (CHIP_PAD_TIGHT + CHIP_OUTLINE) + chipGrow()
		label.Size = UDim2.new(1, -inside, 1, -2 * CHIP_OUTLINE)
		-- at the text floor a long name may still be a px or two wider than its box: it keeps its whole word inside
		-- the pill's padding
		Kit.shrinkToFit(label, CHIP_TEXT)
	end
	if fit then
		local outline = label:FindFirstChildOfClass("UIStroke") :: UIStroke?
		if outline then
			outline.Thickness = CHIP_FIT_OUTLINE
		end
	end
	c.Parent = parent
	return c
end

-- (petsRead, issue 1461) A gain in words ("+40% tip money", "Next: +10% speed") is green. GAIN was picked on white,
-- where it is 4.3 to 1; GAIN_STRONG is 5.4 to 1 there. Kit.gain() is the one to draw with.
Kit.GAIN = Color3.fromHex("2E8B3A")
Kit.GAIN_STRONG = Color3.fromHex("1E7A45")
Kit.PETS_READ_FLAG = "petsRead" -- CrateViewRules.READ_FLAG
function Kit.gain(): Color3
	return if LiveFlags.isOn(Kit.PETS_READ_FLAG) then Kit.GAIN_STRONG else Kit.GAIN
end

-- An empty pet slot's "+" (issue 1034, Derek saw empty slots as plain grey circles): a small green round badge at the
-- box's bottom right, so the box reads as "put a pet here". With petsRead the badge is the deeper green: the white
-- "+" was 2.0 to 1 on the mint and is 5.4 to 1 on this.
function Kit.plusBadge(box: GuiObject): Frame
	local badge = Instance.new("Frame")
	badge.Name = "Plus"
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.fromScale(0.86, 0.86)
	badge.Size = UDim2.fromScale(0.42, 0.42)
	badge.BackgroundColor3 = if LiveFlags.isOn(Kit.PETS_READ_FLAG)
		then Kit.GAIN_STRONG
		else Color3.fromHex("5BCB8A")
	badge.ZIndex = box.ZIndex + 2
	Kit.corner(badge, UDim.new(0.5, 0))
	Kit.stroke(badge, 2)
	local plus = Instance.new("TextLabel")
	plus.Name = "Glyph"
	plus.BackgroundTransparency = 1
	plus.Size = UDim2.fromScale(1, 1)
	plus.Text = "+"
	plus.TextScaled = true -- one glyph that fills its badge
	plus.TextColor3 = Kit.WHITE
	plus.Font = Kit.FONT
	plus.ZIndex = badge.ZIndex
	plus.Parent = badge
	badge.Parent = box
	return badge
end

return Kit
