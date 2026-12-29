--!strict
-- ButtonInk: readable words on the bright menu buttons, behind the switch menuContrast3 (issue 1096, part 2 of
-- Derek's "contrast in menus is really bad", from Sync's iPhone check of menuContrast2). Window.new hands each
-- window's card here, and while the switch is on:
--   * a button's white words (Buy, Build, Level up, Claim, Save, Wash next, Favourite, Like, Reset my game, the X)
--     get a thick ink outline, the way the HUD pills and the shop prices already draw theirs (Kit.outlined). A
--     TextButton's own UIStroke draws its border, so the words are drawn again by a child label with the outline,
--     and the button's own words are hidden under it;
--   * the light tick green on the pale green "done" fill becomes a deeper green (2.7 to 4.8 to 1);
--   * the gold words (Kit.GOLD_INK, the Cat Index "+100", the recap's coins) become a deeper gold (3.2 to 4.7 to 1
--     on the Cat Index's pink band);
--   * the old cream to beige soft buttons (the Helpers "Takes:" chip, Rename's secondary button) turn white to a pale
--     lilac, the look of the white cards around them.
-- Settings puts each of its rows on a white card under the same switch (Settings.luau).
-- Each piece keeps its own values in attributes, so turning the switch off puts every piece back exactly. Nothing
-- else changes: fills, sizes and words stay as the window drew them.
-- inkReach (issue 1463): three green and mint buttons are not on a window card, so they kept the old 1 px edge:
-- Suds's "Show me", the recap's "Next cat" and the shop info card's "Close". Their cards are watched too, each with
-- the switch inkReach as a second key, so their words change only while both switches are on.
--
-- inkSteady (issues 4783, 4685): the words are drawn again once for a change, however many properties of the button it
-- wrote, and their outline is written only when the button gives it a new colour or thickness. Every redraw wrote the
-- button's own over what UI/WarmTheme and UI/TextInk had made of it, and they put theirs back, again and again.
--
--   ButtonInk.watch(card)        applies the above to the window card and everything in it, now and as it changes
--   ButtonInk.watch(card, also)  the same, but only while the switch `also` is on as well
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local Kit = require(script.Parent:WaitForChild("Kit"))

local ButtonInk = {}

ButtonInk.FLAG = "menuContrast3"
ButtonInk.REACH_FLAG = "inkReach"
ButtonInk.OUTLINE = 3 -- design px, as Kit.outlined
ButtonInk.TICK_GREEN = Color3.fromHex("3FA868")
ButtonInk.TICK_STRONG = Color3.fromHex("1E7A45")
ButtonInk.GOLD_STRONG = Color3.fromHex("6B4200")
ButtonInk.SOFT_TOP, ButtonInk.SOFT_BOTTOM = Color3.fromHex("FFF6EC"), Color3.fromHex("ECDCCA")
-- (greenWords, issue 1520; Derek 2026-12-03: "the big green buttons look a little funny and the color of green coming
-- inbetween letters like O") on the shared green button the words' outline is a thinner dark green, so the hole of an
-- O, a or 0 is a calm green framed in green, not a bright blot framed in ink. White on the dark green is 6.6 to 1.
ButtonInk.GREEN_FLAG = "greenWords"
ButtonInk.EVERY_FLAG = "inkEvery" -- (issue 3517) see ButtonInk.own
ButtonInk.STEADY_FLAG = "inkSteady"
ButtonInk.GREEN_TOP = Color3.fromHex("7BE85A") -- the shared green button's gradient top
ButtonInk.GREEN_EDGE = Color3.fromHex("1F6B34")
ButtonInk.GREEN_OUTLINE = 2 -- design px
ButtonInk.CLEAN = ColorSequence.new(Color3.fromHex("FFFFFF"), Color3.fromHex("F1E9FB"))

local LABEL = "InkWords" -- the child label that draws a button's words with their outline
local OWN_TEXT = "Ink_TextTransparency" -- attribute: the button's own text transparency while the switch is on
local OWN_STROKE = "Ink_TextStrokeTransparency"
local OWN_COLOUR = "Ink_TextColor3" -- attribute: a label's own text colour while the switch is on
local OWN_SEQUENCE = "Ink_Color" -- attribute: a soft button gradient's own colours while the switch is on
-- The button's own words are parked at this, not 1: it still draws nothing, and a window's own write of 1 (to hide
-- the words) is always a change, so its listener hears it and the outlined label hides too (Review-QA on 1118).
local PARKED = 0.999

-- Properties the outlined label copies from its button, so it always draws the same words in the same place.
local MIRROR = {
	"Text",
	"FontFace",
	"TextSize",
	"TextScaled",
	"TextWrapped",
	"TextXAlignment",
	"TextYAlignment",
	"RichText",
	"LineHeight",
	"TextTruncate",
	"ZIndex",
}

-- The kinds of piece this module changes.
local INKED = { TextButton = true, TextLabel = true, UIGradient = true }

-- Every watched card, with the second switch it waits for (nil for a window card).
local cards: { { card: Frame, also: string? } } = {}

-- Whether a card that also waits for the switch `also` is drawn with the ink now.
local function inked(also: string?): boolean
	return LiveFlags.isOn(ButtonInk.FLAG) and (also == nil or LiveFlags.isOn(also))
end

local function same(a: Color3, b: Color3): boolean
	return math.abs(a.R - b.R) < 0.004
		and math.abs(a.G - b.G) < 0.004
		and math.abs(a.B - b.B) < 0.004
end

-- A button whose words are white: the bright green, blue, coral and red buttons (Window.button).
local function whiteWords(button: TextButton): boolean
	return same(button.TextColor3, Kit.WHITE) and button.Text ~= ""
end

local function copy(button: TextButton, label: TextLabel)
	for _, property in MIRROR do
		(label :: any)[property] = (button :: any)[property]
	end
	local floor = button:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint?
	local mine = label:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint?
	if floor and mine then
		mine.MinTextSize, mine.MaxTextSize = floor.MinTextSize, floor.MaxTextSize
	elseif floor then
		floor:Clone().Parent = label
	elseif mine then
		mine:Destroy()
	end
	-- last: UI/TextInk copies the constraint on to the words' face when this changes (issue 4673)
	label:SetAttribute(Kit.KEPT_SMALL, button:GetAttribute(Kit.KEPT_SMALL))
end

-- Our own TextTransparency writes on each button that its listener has not seen yet.
local pending: { [TextButton]: number? } = {}

-- Whether writing `value` over `current` would change nothing. Roblox keeps TextTransparency as a 32-bit float, so
-- after a write of 0.999 it reads back 0.9990000129: an exact == never matched, each re-park counted a write that
-- fired no signal, and the leaked count swallowed the window's own later writes (Sync on 1124).
function ButtonInk.unchanged(current: number, value: number): boolean
	return math.abs(current - value) < 1e-4
end

-- Writes the button's text transparency, counted so its listener knows the write is ours. A write that changes
-- nothing fires no signal, so it is not counted.
local function setText(button: TextButton, value: number)
	if ButtonInk.unchanged(button.TextTransparency, value) then
		return
	end
	pending[button] = (pending[button] or 0) + 1
	button.TextTransparency = value
end

-- The button's own text transparency: kept in an attribute while its words are drawn by the label.
local function ownTransparency(button: TextButton): number
	local kept = button:GetAttribute(OWN_TEXT)
	return if typeof(kept) == "number" then kept else button.TextTransparency
end

-- (greenWords) Whether `button` wears the shared green gradient: Window.button marks it (attribute GREEN_MARK).
ButtonInk.GREEN_MARK = "GreenButton"
function ButtonInk.isGreen(button: Instance): boolean
	return button:GetAttribute(ButtonInk.GREEN_MARK) == true
end

-- (greenWords) Whether a gradient top colour is the shared green's.
function ButtonInk.isGreenTop(top: Color3): boolean
	return same(top, ButtonInk.GREEN_TOP)
end

-- (calmWords, issue 1859; Derek 2026-12-06: "Its the background coming through gaps in letters for example O has a
-- gap in middle it comes through its not just store its everywhere with text and a background maybe a outline of
-- letters on the inside also would fix") what greenWords did for the green button, for every coloured button: the
-- words' outline is a thinner dark shade of the button's own colour, so the hole of an O, b or 4 is the button's
-- colour framed in its own dark shade and not a bright blot framed in ink. A white or grey button keeps the ink.
ButtonInk.CALM_FLAG = "calmWords"
ButtonInk.FILL_MARK = "InkFill" -- attribute: a Window.button's lower face colour
ButtonInk.CALM_OUTLINE = 2 -- design px
ButtonInk.CALM_DARK = 0.4 -- of the fill's brightness
ButtonInk.CALM_LEAST = 0.25 -- a fill less colourful than this (white, cream, grey) keeps the ink outline

-- (calmWords) The dark shade of a fill for its words' outline; nil for a fill with too little colour.
function ButtonInk.calmEdge(fill: Color3): Color3?
	local hue, colour, bright = fill:ToHSV()
	if colour < ButtonInk.CALM_LEAST then
		return nil
	end
	return Color3.fromHSV(hue, math.min(1, colour * 1.2 + 0.1), bright * ButtonInk.CALM_DARK)
end

-- (greenWords, calmWords) The outline for `button`'s words: colour and thickness.
function ButtonInk.edgeOf(button: Instance): (Color3, number)
	if LiveFlags.isOn(ButtonInk.CALM_FLAG) and button:IsA("GuiObject") then
		-- Window.button keeps its face's lower, darker colour in FILL_MARK; another button gives its own fill
		local kept = button:GetAttribute(ButtonInk.FILL_MARK)
		local fill: Color3 = if typeof(kept) == "Color3"
			then kept
			else (button :: GuiObject).BackgroundColor3
		local calm = ButtonInk.calmEdge(fill)
		if calm then
			return calm, ButtonInk.CALM_OUTLINE
		end
	end
	if LiveFlags.isOn(ButtonInk.GREEN_FLAG) and ButtonInk.isGreen(button) then
		return ButtonInk.GREEN_EDGE, ButtonInk.GREEN_OUTLINE
	end
	return Kit.INK, ButtonInk.OUTLINE
end

-- The colour and thickness each outline was last given here.
local given: { [UIStroke]: { colour: Color3, thickness: number } } = setmetatable(
	{},
	{ __mode = "k" }
) :: any

local function giveEdge(edge: UIStroke, button: TextButton)
	local colour, thickness = ButtonInk.edgeOf(button)
	local last = given[edge]
	if
		last ~= nil
		and last.colour == colour
		and last.thickness == thickness
		and LiveFlags.isOn(ButtonInk.STEADY_FLAG)
	then
		return -- what it shows now is what WarmTheme and TextInk made of this very edge
	end
	given[edge] = { colour = colour, thickness = thickness }
	edge.Color, edge.Thickness = colour, thickness
end

local function outline(button: TextButton, on: boolean)
	local found = button:FindFirstChild(LABEL)
	local label: TextLabel? = if found and found:IsA("TextLabel") then found :: TextLabel else nil
	-- words the window hides on purpose stay hidden
	if on and whiteWords(button) and ownTransparency(button) < 0.99 then
		if label == nil then
			local made = Instance.new("TextLabel")
			made.Name = LABEL
			made.BackgroundTransparency = 1
			made.Size = UDim2.fromScale(1, 1)
			made.TextColor3 = Kit.WHITE
			made.ZIndex = button.ZIndex
			made.Active = false
			local stroke = Instance.new("UIStroke")
			stroke.Color = Kit.INK
			stroke.Thickness = ButtonInk.OUTLINE
			stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
			stroke.LineJoinMode = Enum.LineJoinMode.Round
			stroke.Parent = made
			made.Parent = button
			label = made
		end
		local words: TextLabel = label :: TextLabel
		local found = words:FindFirstChildOfClass("UIStroke")
		if found then
			giveEdge(found :: UIStroke, button)
		end
		copy(button, words)
		words.TextTransparency = ownTransparency(button)
		if typeof(button:GetAttribute(OWN_TEXT)) ~= "number" then
			button:SetAttribute(OWN_TEXT, button.TextTransparency)
			button:SetAttribute(OWN_STROKE, button.TextStrokeTransparency)
		end
		setText(button, PARKED)
		button.TextStrokeTransparency = 1
	else
		if label then
			label:Destroy()
		end
		local text = button:GetAttribute(OWN_TEXT)
		local stroke = button:GetAttribute(OWN_STROKE)
		if typeof(text) == "number" then
			setText(button, text)
		end
		if typeof(stroke) == "number" then
			button.TextStrokeTransparency = stroke
		end
		button:SetAttribute(OWN_TEXT, nil)
		button:SetAttribute(OWN_STROKE, nil)
	end
end

-- The deeper colour for a label's own text colour, or nil to leave it.
local function deeper(own: Color3): Color3?
	if same(own, ButtonInk.TICK_GREEN) then
		return ButtonInk.TICK_STRONG
	elseif same(own, Kit.GOLD_INK) then
		return ButtonInk.GOLD_STRONG
	end
	return nil
end

local function recolour(label: TextLabel, on: boolean)
	local kept = label:GetAttribute(OWN_COLOUR)
	local own: Color3 = if typeof(kept) == "Color3" then kept else label.TextColor3
	local strong = deeper(own)
	if on and strong then
		if typeof(kept) ~= "Color3" then
			label:SetAttribute(OWN_COLOUR, own)
		end
		label.TextColor3 = strong
	elseif typeof(kept) == "Color3" then
		label:SetAttribute(OWN_COLOUR, nil)
		label.TextColor3 = kept
	end
end

-- Whether `sequence` is the old cream to beige soft button.
local function soft(sequence: ColorSequence): boolean
	local points: { ColorSequenceKeypoint }? = sequence.Keypoints
	return points ~= nil
		and #points == 2
		and same(points[1].Value, ButtonInk.SOFT_TOP)
		and same(points[2].Value, ButtonInk.SOFT_BOTTOM)
end

local function clean(gradient: UIGradient, on: boolean)
	local kept = gradient:GetAttribute(OWN_SEQUENCE)
	local own: ColorSequence = if typeof(kept) == "ColorSequence" then kept else gradient.Color
	if on and soft(own) and gradient.Parent and gradient.Parent:IsA("TextButton") then
		if typeof(kept) ~= "ColorSequence" then
			gradient:SetAttribute(OWN_SEQUENCE, own)
		end
		gradient.Color = ButtonInk.CLEAN
	elseif typeof(kept) == "ColorSequence" then
		gradient:SetAttribute(OWN_SEQUENCE, nil)
		gradient.Color = kept
	end
end

local function apply(piece: Instance, on: boolean)
	if piece:IsA("UIGradient") then
		clean(piece :: UIGradient, on)
	elseif piece:IsA("TextButton") then
		outline(piece :: TextButton, on)
	elseif piece:IsA("TextLabel") and piece.Name ~= LABEL then
		recolour(piece :: TextLabel, on)
	end
end

-- (inkEvery) Whether a button sits on a watched card whose ink is on; set below, once the cards list is known.
local onCard: (Instance) -> boolean = function(_: Instance): boolean
	return false
end

-- Pieces already followed. A piece moved to another parent inside the card (Settings moves its Feedback and Reset
-- buttons between its columns on a phone) fires DescendantAdded again: a second set of listeners made each of our own
-- writes look like the window's, so the outlined words hid themselves and the buttons showed no words at all.
local followed: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- (inkSteady) The buttons whose words are drawn again when this step's writes are all in, each with its own redraw.
local redraws: { [TextButton]: () -> () } = {}
local function redrawAll()
	local list = redraws
	redraws = {}
	for _, redraw in list do
		redraw()
	end
end

-- A window that redraws a button or a label: its new words or colour are its own, applied again while on.
local function follow(piece: Instance, also: string?)
	if followed[piece] then
		return
	end
	followed[piece] = true
	if piece:IsA("TextButton") then
		local button = piece :: TextButton
		local function redraw()
			-- (inkEvery) a button followed for the switch keeps its words also while it sits on a watched card
			if inked(also) or (also == ButtonInk.EVERY_FLAG and onCard(button)) then
				outline(button, true)
			end
		end
		local function again()
			if not LiveFlags.isOn(ButtonInk.STEADY_FLAG) then
				redraw()
				return
			end
			if next(redraws) == nil then
				task.defer(redrawAll)
			end
			redraws[button] = redraw
		end
		for _, property in MIRROR do
			button:GetPropertyChangedSignal(property):Connect(again)
		end
		-- (issue 4673) its words are held at their usual size, or let go: the label's constraint is a copy
		button:GetAttributeChangedSignal(Kit.KEPT_SMALL):Connect(again)
		-- a button destroyed before its redraw is not drawn again: a write on it is never heard, so its count in
		-- `pending` would keep it for the whole session (the quest book's tabs, leakcheck QuestsOpen)
		button.Destroying:Connect(function()
			redraws[button] = nil
			pending[button] = nil
		end)
		-- at once, also with inkSteady: words turned dark get the button's own edge back, before the window that turned
		-- them writes an edge of its own
		button:GetPropertyChangedSignal("TextColor3"):Connect(redraw)
		button:GetPropertyChangedSignal("TextTransparency"):Connect(function()
			local mine: number? = pending[button]
			if mine ~= nil then
				-- one of our own writes: with deferred signals this runs after the write's turn ended, so a count of
				-- writes still to be seen tells them apart, not a flag cleared in that turn (Review-QA on 1116)
				pending[button] = if mine > 1 then mine - 1 else nil
				return
			end
			-- the window set its own transparency (1 included, to hide the words): it is the button's own, and the
			-- label follows it (gone while hidden, back when shown again)
			if button:FindFirstChild(LABEL) then
				button:SetAttribute(OWN_TEXT, button.TextTransparency)
				setText(button, PARKED)
			end
			again()
		end)
	elseif piece:IsA("TextLabel") and piece.Name ~= LABEL then
		local label = piece :: TextLabel
		label:GetPropertyChangedSignal("TextColor3"):Connect(function()
			if not inked(also) then
				return
			end
			local now = label.TextColor3
			local kept = label:GetAttribute(OWN_COLOUR)
			if typeof(kept) == "Color3" then
				local ours = deeper(kept)
				if ours and same(now, ours) then
					return -- our own write
				end
			end
			label:SetAttribute(OWN_COLOUR, nil)
			recolour(label, true)
		end)
	end
end

local function applyAll(card: Frame, also: string?)
	local on = inked(also)
	for _, piece in card:GetDescendants() do
		apply(piece, on)
	end
end

-- Every watched card again, after a switch changed. A card that was destroyed (the shop's info card is made anew
-- each time it opens) is dropped from the list here.
local function applyEvery()
	for index = #cards, 1, -1 do
		local entry = cards[index]
		if entry.card.Parent == nil then
			table.remove(cards, index)
		else
			applyAll(entry.card, entry.also)
		end
	end
end

local heard: { [string]: boolean } = {}
local function hear(flag: string)
	if heard[flag] then
		return
	end
	heard[flag] = true
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
		:Connect(applyEvery)
end

function ButtonInk.watch(card: Frame, also: string?)
	hear(ButtonInk.GREEN_FLAG)
	hear(ButtonInk.CALM_FLAG)
	table.insert(cards, { card = card, also = also })
	if also then
		hear(also)
	end
	for _, piece in card:GetDescendants() do
		follow(piece, also)
	end
	card.DescendantAdded:Connect(function(piece: Instance)
		if not INKED[piece.ClassName] then
			return -- most of a window: one look, not one for each kind there is
		end
		follow(piece, also)
		apply(piece, inked(also))
	end)
	applyAll(card, also)
end

-- (inkEvery, issue 3517; Derek 2026-12-17: "I said change the nice button to not be green on green") A UIGradient
-- tints its parent's own text, so a Window.button whose card is not watched above (the pet reveal's "Nice!", popup
-- cards) drew its white words in its own green on its green face. While the switch is on, Window.button hands every
-- button here and its words are drawn by the outlined label as on a window card; a button that later lands on a
-- watched card is the same button, already followed, and gets the same words. Off: the button's own words come back.
local owned: { [TextButton]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function ownOn(): boolean
	return LiveFlags.isOn(ButtonInk.EVERY_FLAG) and inked(nil)
end

local function applyOwned()
	local on = ownOn()
	for button in owned do
		if on then
			follow(button, ButtonInk.EVERY_FLAG)
			outline(button, true)
		elseif button:FindFirstChild(LABEL) and not ButtonInk.onWatchedCard(button) then
			outline(button, false)
		end
	end
end

-- Whether `button` sits on a card watched by ButtonInk.watch whose ink is on now.
function ButtonInk.onWatchedCard(button: Instance): boolean
	for _, entry in cards do
		if button:IsDescendantOf(entry.card) and inked(entry.also) then
			return true
		end
	end
	return false
end

function ButtonInk.own(button: TextButton)
	owned[button] = true
	if ownOn() then
		follow(button, ButtonInk.EVERY_FLAG)
		outline(button, true)
	end
end
onCard = ButtonInk.onWatchedCard

hear(ButtonInk.FLAG)
ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. ButtonInk.EVERY_FLAG)
	:Connect(applyOwned)
ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. ButtonInk.FLAG)
	:Connect(applyOwned)

return ButtonInk
