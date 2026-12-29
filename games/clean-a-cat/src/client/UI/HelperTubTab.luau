--!strict
-- HelperTubTab: the Helpers window's Your tub tab (switch helperTabs, issue 2218; Design-Agent's spec
-- features/helper-tabs.md). From top to bottom: five cards (tin, then the Tub look line's four steps), one line with
-- the look the tubs have now and what it pays, one big button for the next step and, on tall screens only, a small
-- line with what that step adds and how long it takes. Everything comes from HelperTabRules.view, so it agrees with
-- the Build window's Tub look row. The cards are not pressable. The button asks (HelpersWindow's onTub listeners);
-- the UI fires no remote. No Robux here: Finish now stays in the Build window.
--
--   HelperTubTab.draw(view, parent, size, width, pressed)  draws the tab into `parent` (cleared first) and returns
--                                                          the green button when there is one (controller focus)
--   HelperTubTab.height(view, short)                       the design px tall draw makes it (tubInBuild: the Build
--                                                          window's list counts it to size its scroll)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
local HelperTabRules = require(Shared:WaitForChild("HelperTabRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local LockWordsRules = require(Shared:WaitForChild("LockWordsRules"))

local BrightRow = require(script.Parent:WaitForChild("BrightRow"))
local DeviceWords = require(script.Parent:WaitForChild("DeviceWords"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local LockLook = require(script.Parent:WaitForChild("LockLook"))
local ShortLook = require(script.Parent:WaitForChild("ShortLook"))

local HelperTubTab = {}

local BRIGHT_FLAG = "buildBright" -- (issue 5181) the cards in the Build window's strong colours

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local GREY_TOP, GREY_BOTTOM = Color3.fromHex("C9C4CF"), Color3.fromHex("A39DAA")
local GREY = Color3.fromHex("8C8696")
local TIER_GOLD = Color3.fromHex("FFC94D")
local BAR_FILL = Color3.fromHex("3DBF3F")
local CARD_GAP = 10 -- design px between two cards
local MIN_TAP = 44 -- real px
local TEXT_FLOOR = 19 -- Kit's MIN_TEXT
local MEASURE_SLACK = 1.08

-- Design px: full, then short (a design height under 560).
local SIZES = {
	full = {
		picW = 96,
		picH = 78,
		line = 22,
		text = 20,
		icon = 26,
		button = 60,
		buttonW = 360,
		gap = 10,
	},
	short = {
		picW = 76,
		picH = 60,
		line = 19,
		text = 19,
		icon = 22,
		button = 60,
		buttonW = 360,
		gap = 6,
	},
}
export type Size = typeof(SIZES.full)

function HelperTubTab.size(short: boolean): Size
	return if short then SIZES.short else SIZES.full
end

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function words(name: string, parent: Instance, size: number, text: string): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.INK
	label.TextSize = size
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromOffset(0, size + 6)
	label.Text = text
	Kit.minText(label)
	label.Parent = parent
	return label
end

local function measure(text: string, size: number): number
	local drawn = math.max(size, TEXT_FLOOR)
	return TextService:GetTextSize(text, drawn, Kit.FONT, Vector2.new(2000, 200)).X * MEASURE_SLACK
end

-- A row of pieces laid left to right, centred.
local function strip(name: string, parent: Instance, height: number, gap: number): Frame
	local row = frame(name, parent)
	row.Size = UDim2.new(1, 0, 0, height)
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, gap)
	list.Parent = row
	return row
end

local function picture(
	name: string,
	icon: string,
	parent: Instance,
	side: number,
	order: number
): Frame
	local box = frame(name, parent)
	box.LayoutOrder = order
	box.Size = UDim2.fromOffset(side, side)
	Icons.draw(icon, box)
	return box
end

local function tierBadge(tier: number, parent: Instance, side: number, order: number): Frame
	local badge = frame("OpensTier", parent)
	badge.LayoutOrder = order
	badge.Size = UDim2.fromOffset(side, side)
	badge.BackgroundTransparency = 0
	badge.BackgroundColor3 = if LockLook.on() then LockLook.TIER_FILL else TIER_GOLD -- (lockDark) never a coin
	Kit.corner(badge, UDim.new(0.5, 0))
	Kit.stroke(badge, 2)
	local number = Instance.new("TextLabel")
	number.Name = "Number"
	number.BackgroundTransparency = 1
	number.Size = UDim2.fromScale(1, 1)
	number.Font = Kit.FONT
	number.Text = tostring(tier)
	number.TextScaled = true
	number.TextColor3 = Kit.INK
	number.Parent = badge
	-- the digit well inside the round, as the Build window's badge
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0.18, 0), UDim.new(0.18, 0)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0.18, 0), UDim.new(0.18, 0)
	pad.Parent = number
	return badge
end

local function tick(parent: Instance, size: number, order: number): TextLabel
	local mark = words("Tick", parent, size + 4, "✓")
	mark.LayoutOrder = order
	mark.TextColor3 = Kit.TICK
	return mark
end

-- What a card's bottom line shows for its state.
local function stateLine(card: HelperTabRules.Card, row: Frame, s: Size)
	local state = card.state
	if state == "now" or state == "built" then
		tick(row, s.line, 1)
	elseif state == "running" or state == "ready" then
		picture("Clock", "Clock", row, s.icon, 1)
		words(
			"Left",
			row,
			s.line,
			if state == "ready" then "0s" else BuildViewRules.time(card.left or 0)
		).LayoutOrder =
			2
	elseif state == "lockedTier" and card.lockTier then
		picture("Lock", "Lock", row, s.icon, 1)
		tierBadge(card.lockTier, row, s.icon + 6, 2)
	elseif state == "lockedBuild" and card.lockIcon then
		picture("Lock", "Lock", row, s.icon, 1)
		picture("Opens", card.lockIcon, row, s.icon + 4, 2)
	elseif card.price then
		picture("Coin", "Coins", row, s.icon, 1)
		words("Price", row, s.line, HelperTabRules.digits(card.price)).LayoutOrder = 2
	end
end

local function says(card: HelperTabRules.Card): string
	local bonus = if card.pay then `, {HelperTabRules.percent(card.pay)} coins` else ""
	return `{card.name} tubs{bonus}, {card.state}`
end

local function drawCard(
	card: HelperTabRules.Card,
	index: number,
	parent: Instance,
	s: Size,
	w: number,
	h: number
)
	local box = frame(`Card{index}`, parent)
	box.LayoutOrder = index
	box.Size = UDim2.fromOffset(w, h)
	box.BackgroundTransparency = 0
	box.BackgroundColor3 = Kit.WHITE
	box:SetAttribute("Says", says(card))
	Kit.corner(box, UDim.new(0, 16))
	local edge = Kit.stroke(box, if card.state == "now" then 5 else 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = if card.state == "now" then Kit.GOLD else Kit.INK
	-- the picture and the bonus, laid top down; the state line sits at the foot, over the shade on a greyed card
	local content = frame("Content", box)
	content.Size = UDim2.new(1, 0, 1, -(s.icon + 8))
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Bottom
	list.Padding = UDim.new(0, 2)
	list.Parent = content
	local art = frame("Picture", content)
	art.LayoutOrder = 1
	art.Size = UDim2.fromOffset(s.picW, s.picH)
	Icons.draw(card.icon, art)
	local bonus = strip("Bonus", content, s.line + 6, 4)
	bonus.LayoutOrder = 2
	if card.pay then
		picture("Coin", "Coins", bonus, s.icon, 1)
		words("Digits", bonus, s.line, HelperTabRules.percent(card.pay)).LayoutOrder = 2
	else
		words("Start", bonus, s.line, "start").LayoutOrder = 1
	end
	-- greyed: a locked step, and a little for a later one
	local locked = card.state == "lockedTier" or card.state == "lockedBuild"
	if locked or card.state == "later" then
		local shade = frame("Shade", box)
		shade.Size = UDim2.fromScale(1, 1)
		shade.BackgroundTransparency = if locked then 0.55 else 0.75
		shade.BackgroundColor3 = GREY
		if locked and LockLook.on() then
			-- (lockDark, issue 2601) the same dark as every locked row
			shade.BackgroundColor3 = LockLook.SHADE
			shade.BackgroundTransparency = LockLook.see()
		end
		shade.ZIndex = 2
		Kit.corner(shade, UDim.new(0, 16))
	end
	local bottom = strip("State", box, s.icon + 6, 4)
	bottom.AnchorPoint = Vector2.new(0, 1)
	bottom.Position = UDim2.new(0, 0, 1, -4)
	bottom.ZIndex = 3
	stateLine(card, bottom, s)
	if LiveFlags.isOn(BRIGHT_FLAG) and not locked then
		local mine = card.state == "now" or card.state == "built"
		BrightRow.paint(box, if mine then BrightRow.TEAL else BrightRow.ORANGE)
		if card.state == "now" then
			edge.Color = Kit.GOLD -- the tub in use keeps its gold ring
		end
		BrightRow.words(content)
		BrightRow.words(bottom)
	end
	if locked and LockLook.wordsOn() then
		-- (lockTierText, issue 2786) white words over the dark card: "Locked until" over "Tier 3" in place of the
		-- bonus, the lock and the tier disc, or "Locked" above the lock and the picture of the build that opens it
		local tierLock = card.state == "lockedTier" and card.lockTier ~= nil
		bottom.Visible = not tierLock
		-- the two lines take the bonus's place too: the dark picture keeps its room, no words over words
		-- (its pieces only: the strip keeps its room, so the picture above it does not move)
		if tierLock then
			for _, piece in bonus:GetChildren() do
				if piece:IsA("GuiObject") then
					(piece :: GuiObject).Visible = false
				end
			end
		end
		-- at the card's foot, under its picture: the picture still says what it is
		local line = LockLook.words(box, LockWordsRules.line(card.lockTier, nil, true), s.line + 2)
		line.AnchorPoint = Vector2.new(0.5, 1)
		local high = s.line * 2 + 8
		line.Position = if tierLock
			then UDim2.new(0.5, 0, 1, -4)
			else UDim2.new(0.5, 0, 1, -(s.icon + 10))
		line.Size = UDim2.new(1, -10, 0, if tierLock then high else s.line + 6)
	end
end

-- The look line: "Wood tubs:" then the coin picture and "+10% for every cat you wash"; "Tin tubs" alone.
local function drawLook(view: HelperTabRules.View, parent: Instance, s: Size, order: number)
	local row = strip("Look", parent, s.text + 10, 6)
	row.LayoutOrder = order
	local first, digits = HelperTabRules.lookLine(view)
	words("Words", row, s.text, first).LayoutOrder = 1
	if digits then
		picture("Coin", "Coins", row, s.icon, 2)
		words("Digits", row, s.text, digits).LayoutOrder = 3
	end
end

local function gradient(parent: Instance, top: Color3, bottom: Color3)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(top, bottom)
	g.Parent = parent
end

-- The bar in place of the button while a step is being built (or waits for its tap): filled by the time gone.
local function drawBar(
	button: HelperTabRules.Button,
	parent: Instance,
	s: Size,
	height: number,
	order: number
)
	local bar = frame("Progress", parent)
	bar.LayoutOrder = order
	bar.Size = UDim2.fromOffset(s.buttonW, height)
	bar.BackgroundTransparency = 0
	bar.BackgroundColor3 = Kit.WHITE
	Kit.corner(bar, UDim.new(0.5, 0))
	Kit.stroke(bar, 3)
	local total = math.max(1, button.seconds or 1)
	local gone = if button.state == "ready"
		then 1
		else math.clamp(1 - (button.left or 0) / total, 0, 1)
	local fill = frame("Fill", bar)
	fill.Size = UDim2.fromScale(math.max(gone, 0.08), 1)
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = BAR_FILL
	Kit.corner(fill, UDim.new(0.5, 0))
	local over = strip("Words", bar, height, 6)
	over.ZIndex = 2
	picture("Clock", "Clock", over, s.icon, 1).ZIndex = 2
	local left = words(
		"Left",
		over,
		s.text,
		if button.state == "ready"
			then DeviceWords.say(BuildViewRules.READY_SAY) -- (deviceWords)
			else BuildViewRules.time(button.left or 0)
	)
	left.LayoutOrder = 2
	left.ZIndex = 2
end

-- The one button. Returns it when it is green (focus lands there).
local function drawButton(
	button: HelperTabRules.Button,
	view: HelperTabRules.View,
	parent: Instance,
	s: Size,
	height: number,
	order: number,
	pressed: (id: string) -> ()
): TextButton?
	local state = button.state
	if state == "running" or state == "ready" then
		drawBar(button, parent, s, height, order)
		return nil
	end
	if state == "done" then
		local row = strip("Done", parent, height, 8)
		row.LayoutOrder = order
		tick(row, s.text + 14, 1)
		words("Words", row, s.text, `{view.look} tubs:`).LayoutOrder = 2
		picture("Coin", "Coins", row, s.icon, 3)
		words("Digits", row, s.text, HelperTabRules.percent(view.pay)).LayoutOrder = 4
		return nil
	end
	local green = state == "go"
	local face = Instance.new("TextButton")
	face.Name = "Next"
	face.LayoutOrder = order
	face.Text = ""
	face.AutoButtonColor = green
	face.Active = green
	face.Selectable = green
	face.BackgroundColor3 = Kit.WHITE
	face.BorderSizePixel = 0
	-- (shortRed, issue 3372) not enough coins is a clear red; a busy builder or a lock stays grey
	local greyTop, greyBottom = GREY_TOP, GREY_BOTTOM
	if state == "short" then
		greyTop, greyBottom = ShortLook.face(GREY_TOP, GREY_BOTTOM)
	end
	gradient(face, if green then GREEN_TOP else greyTop, if green then GREEN_BOTTOM else greyBottom)
	Kit.corner(face, UDim.new(0, 18))
	local edge = Kit.stroke(face, 4)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Kit.INK
	local inside = strip("Inside", face, height, 8)
	inside.Size = UDim2.fromScale(1, 1)
	local width = s.buttonW
	if state == "busy" then
		picture("Builder", "ShopBuilder2", inside, height - 14, 1)
		picture("Clock", "Clock", inside, s.icon, 2)
		face:SetAttribute("Says", "Your builder is busy")
	elseif state == "locked" then
		picture("Lock", "Lock", inside, s.icon + 4, 1)
		if button.lockTier then
			tierBadge(button.lockTier, inside, s.icon + 6, 2)
		elseif button.lockIcon then
			picture("Opens", button.lockIcon, inside, height - 14, 2)
		end
		face:SetAttribute("Says", `{button.name or ""}, locked`)
	else
		local name = button.name or ""
		local price = HelperTabRules.digits(button.price or 0)
		words("Name", inside, s.text + 2, name).LayoutOrder = 1
		picture("Coin", "Coins", inside, s.icon, 2)
		words("Price", inside, s.text + 2, price).LayoutOrder = 3
		width = math.max(
			width,
			math.ceil(measure(name, s.text + 2) + measure(price, s.text + 2)) + s.icon + 64
		)
		face:SetAttribute("Says", `{name}, {price} coins`)
	end
	face.Size = UDim2.fromOffset(width, height)
	face.Parent = parent
	if green and button.id then
		local id = button.id
		face.Activated:Connect(function()
			pressed(id)
		end)
		return face
	end
	return nil
end

-- The small line under the button on tall screens: "Then" (coin) "+15%. Takes 5m to build."
local function drawThen(button: HelperTabRules.Button, parent: Instance, s: Size, order: number)
	local rest = HelperTabRules.thenLine(button)
	if rest == nil then
		return
	end
	local row = strip("Then", parent, s.line + 8, 4)
	row.LayoutOrder = order
	local first = words("Words", row, s.line, "Then")
	first.LayoutOrder = 1
	first.FontFace = Kit.BODY_FACE
	first.TextColor3 = Kit.INK_SOFT
	picture("Coin", "Coins", row, s.icon - 4, 2)
	local after = words("Rest", row, s.line, rest)
	after.LayoutOrder = 3
	after.FontFace = Kit.BODY_FACE
	after.TextColor3 = Kit.INK_SOFT
end

-- (tubTabFit, issue 3149) the smallest picture a card keeps when the tab is squeezed into a short window, design px
local PIC_MIN = 30

local function heightAt(view: HelperTabRules.View, short: boolean, s: Size): number
	local scale = Kit.screenScale()
	local cardH = s.picH + (s.line + 6) + (s.icon + 6) + 4 + 16
	local high = cardH
		+ s.gap
		+ (s.text + 10)
		+ s.gap
		+ math.max(s.button, math.ceil(MIN_TAP / scale))
	if not short and HelperTabRules.thenLine(view.button) ~= nil then
		high += s.gap + s.line + 8
	end
	return high
end

-- The sizes to draw at: with `most` (design px, tubTabFit) and the tab taller than that, the cards' pictures shrink
-- (to PIC_MIN at the least, keeping their shape) until the cards, the look line and the green button fit.
local function sizeFor(view: HelperTabRules.View, short: boolean, most: number?): Size
	local s = HelperTubTab.size(short)
	if most == nil then
		return s
	end
	local over = heightAt(view, short, s) - most
	if over <= 0 then
		return s
	end
	local squeezed = table.clone(s)
	squeezed.picH = math.max(PIC_MIN, s.picH - math.ceil(over))
	squeezed.picW = math.floor(s.picW * squeezed.picH / s.picH)
	return squeezed
end

-- How tall the tab draws; `most` as in draw.
function HelperTubTab.height(view: HelperTabRules.View, short: boolean, most: number?): number
	return heightAt(view, short, sizeFor(view, short, most))
end

function HelperTubTab.draw(
	view: HelperTabRules.View,
	parent: Frame,
	short: boolean,
	width: number,
	pressed: (id: string) -> (),
	most: number? -- (tubTabFit) the design px the tab may take; the pictures shrink to fit it
): TextButton?
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local s = sizeFor(view, short, most)
	local scale = Kit.screenScale()
	local list = parent:FindFirstChildOfClass("UIListLayout") :: UIListLayout?
	if list == nil then
		local made = Instance.new("UIListLayout")
		made.SortOrder = Enum.SortOrder.LayoutOrder
		made.HorizontalAlignment = Enum.HorizontalAlignment.Center
		made.Padding = UDim.new(0, s.gap)
		made.Parent = parent
	else
		list.Padding = UDim.new(0, s.gap)
	end
	local count = #view.cards
	local cardW = math.floor((width - (count - 1) * CARD_GAP) / count)
	local cardH = s.picH + (s.line + 6) + (s.icon + 6) + 4 + 16
	local cards = strip("Cards", parent, cardH, CARD_GAP)
	cards.LayoutOrder = 1
	for index, card in view.cards do
		drawCard(card, index, cards, s, cardW, cardH)
	end
	drawLook(view, parent, s, 2)
	local height = math.max(s.button, math.ceil(MIN_TAP / scale))
	local green = drawButton(view.button, view, parent, s, height, 3, pressed)
	if not short then
		drawThen(view.button, parent, s, 4)
	end
	return green
end

return HelperTubTab
