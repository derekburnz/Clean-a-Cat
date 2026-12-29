--!strict
-- FeedbackCard: "Send feedback" from Settings (issue 1081, switch feedback; Derek 2026-11-27: "add a feedback option in
-- settings"). Opened only from its Settings button, never by itself.
--
--   FeedbackCard.build(root)   makes the window once and returns its layer ("Feedback")
--   FeedbackCard.reset()       clears the pick and the note (each time Settings opens it; not with feedbackText)
--   FeedbackCard.setFull(full) (feedbackText) no sends left this visit: the card says so and takes no text
--   FeedbackCard.focus()       the cursor in the note (feedbackWalkUp: a keyboard player standing at the mailbox)
--   FeedbackCard.onSend(fn)    fn(choice, note) when Send is pressed: choice one of FeedbackRules.CHOICES, note "" or text
--
-- Four big tap choices in two rows (WORDS), an optional note of at most FeedbackRules.NOTE_MAX characters, and Send,
-- which lights up once a choice is picked. Send closes the window; the server filters the note and shows the thank
-- you itself (FeedbackRules.THANKS), so nothing here says thanks twice. UI never fires remotes: FeedbackController
-- asks the server. With the switch feedbackPics (issue 3889) each choice has its own picture (PICTURES) at the left of
-- its words, so a child who cannot read can pick one.
-- With the switch feedbackText (issue 5033, Derek 2026-12-28) the card is about typing: the text box comes first and is
-- large, the choices are one small optional row under it, and Send lights up once words are typed. Tapping a choice, or
-- Send with nothing typed, puts the cursor in the box, whose hint asks about that choice (ASKS). What was typed stays
-- when the card closes, until it is sent. While a phone's keyboard covers part of the box, the box scrolls so the line
-- being typed stays above it (keepLineSeen); the window itself never moves for it.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FeedbackRules = require(Shared:WaitForChild("FeedbackRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PlainWordsRules = require(Shared:WaitForChild("PlainWordsRules"))

local ButtonPic = require(script.Parent:WaitForChild("ButtonPic"))
local GamepadNav = require(script.Parent:WaitForChild("GamepadNav"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Window = require(script.Parent:WaitForChild("Window"))

local FeedbackCard = {}

FeedbackCard.WINDOW = "Feedback"
FeedbackCard.TITLE = "Send feedback"
FeedbackCard.HINT = "Tell us more (optional)"
-- Design-Agent's words for FeedbackRules.CHOICES, in that order.
FeedbackCard.WORDS = table.freeze({
	love = "I love it",
	hard = "Something is hard",
	bug = "I found a bug",
	idea = "I have an idea",
}) :: { [string]: string }
-- (feedbackText) the choices' words in one row of four, and the box's hint: before a choice, for each, and when full.
FeedbackCard.TAGS = table.freeze({
	love = "Love it",
	hard = "Too hard",
	bug = "Bug",
	idea = "Idea",
}) :: { [string]: string }
FeedbackCard.ASK = "Type here! What should we add or fix?"
FeedbackCard.ASKS = table.freeze({
	love = "Type here! What do you love?",
	hard = "Type here! What is too hard?",
	bug = "Type here! What went wrong?",
	idea = "Type here! What is your idea?",
}) :: { [string]: string }
FeedbackCard.FULL = "Thank you! You can write to us again tomorrow."
-- (feedbackPics, issue 3889) each choice's picture, a name in HUD/Icons.
FeedbackCard.PICS_FLAG = "feedbackPics"
FeedbackCard.PICTURES = table.freeze({
	love = "Heart",
	hard = "Stuck",
	bug = "Bug",
	idea = "Idea",
}) :: { [string]: string }

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local GREY_TOP, GREY_BOTTOM = Color3.fromHex("D9D2E3"), Color3.fromHex("BEB4CC")
local PICKED = Color3.fromHex("FFE98F")
local SCREEN_MARGIN = 64
local SHORT_SHIFT = -40 -- design px above the middle on a short screen: the phone's keyboard comes up from below
local MIN_TAP = 44 -- real px
local NOTE_EDGE = 8 -- design px above and below the note's words
local NOTE_TALL = 16000 -- design px: the note's own height, room for a full text of empty lines at the largest text
local KEY_BAR = 32 -- real px above a phone's keys that the keyboard's bar covers and Roblox leaves out (about 28)
local PIC_SIDE = 8 -- design px left of a choice's picture, and between it and the words
local PIC_ROOM = 10 -- design px a choice is taller than its picture

local SIZES = {
	full = {
		width = 600,
		band = 72,
		title = 34,
		badge = 96,
		pad = 20,
		choice = 64,
		choiceText = 24,
		picture = 48,
		box = 88,
		bigBox = 170,
		tagText = 21,
		boxText = 22,
		button = 60,
		text = 24,
	},
	short = {
		width = 560,
		band = 56,
		title = 28,
		badge = 80,
		pad = 12,
		choice = 58,
		choiceText = 21,
		picture = 46,
		box = 64,
		bigBox = 112,
		tagText = 19,
		boxText = 20,
		button = 54,
		text = 21,
	},
}
type Sizes = typeof(SIZES.full)

type Parts = {
	window: Window.Window,
	pad: UIPadding,
	grid: Frame,
	choices: { [string]: TextButton },
	holder: ScrollingFrame,
	box: TextBox,
	send: TextButton,
}

local parts: Parts? = nil
local picked: string? = nil
local full = false -- (feedbackText) no sends left this visit
local lit = false -- (feedbackText) whether Send was last drawn lit
local sendListeners: { (choice: string, note: string) -> () } = {}

local function textFirst(): boolean
	return LiveFlags.isOn(FeedbackRules.TEXT_FLAG)
end

-- Whether Send would send now: words typed with feedbackText, a choice picked without.
local function ready(p: Parts): boolean
	if textFirst() then
		return not full and FeedbackRules.cleanNote(p.box.Text, FeedbackRules.TEXT_MAX) ~= nil
	end
	return picked ~= nil
end

local function wordsOf(id: string): string
	return (if textFirst() then FeedbackCard.TAGS[id] else FeedbackCard.WORDS[id]) or id
end

-- (feedbackPics) The picture and the words of a choice, side by side in its button; the button's own words go. With
-- the switch off the button's own words are all there is, and nothing is made.
local function picture(button: TextButton, id: string, on: boolean, s: Sizes)
	local pic = button:FindFirstChild("Picture") :: Frame?
	local words = button:FindFirstChild("Words") :: TextLabel?
	button.Text = if on then "" else wordsOf(id)
	if not on then
		if pic and words then
			pic.Visible, words.Visible = false, false
		end
		return
	end
	if pic == nil or words == nil then
		local holder = Instance.new("Frame")
		holder.Name = "Picture"
		holder.BackgroundTransparency = 1
		holder.AnchorPoint = Vector2.new(0, 0.5)
		holder.Parent = button
		Icons.draw(FeedbackCard.PICTURES[id] or "Heart", holder)
		local label = Instance.new("TextLabel")
		label.Name = "Words"
		label.BackgroundTransparency = 1
		label.Font = Kit.FONT
		label.TextColor3 = Kit.INK
		label.TextWrapped = true
		Kit.minText(label)
		label.Parent = button
		pic, words = holder, label
	end
	local shownPic, shownWords = pic :: Frame, words :: TextLabel
	shownPic.Visible, shownWords.Visible = true, true
	shownPic.Size = UDim2.fromOffset(s.picture, s.picture)
	shownPic.Position = UDim2.new(0, PIC_SIDE, 0.5, 0)
	local left = PIC_SIDE + s.picture + PIC_SIDE / 2
	shownWords.Position = UDim2.fromOffset(left, 0)
	shownWords.Size = UDim2.new(1, -left - PIC_SIDE / 2, 1, 0)
	shownWords.Text = wordsOf(id)
	shownWords.TextSize = if textFirst() then s.tagText else s.choiceText
end

-- Sets how far the note scrolls, and scrolls it so the line being typed is seen, above a phone's keyboard too (the part
-- of the box behind the keyboard is added under the text). Follows only with the cursor at the end of the text.
-- The canvas is set by hand from the text's own height, in a box always tall enough for all of it: with
-- AutomaticCanvasSize and the box's AutomaticSize together, Roblox stopped growing the box once it filled the holder,
-- so the lines after that showed nowhere (Studio, issue 5033).
local function keepLineSeen(holder: ScrollingFrame, box: TextBox)
	local high, design = holder.AbsoluteSize.Y, holder.Size.Y.Offset
	if high <= 0 or design <= 0 then
		return
	end
	local scale = high / design
	local keyTop: number? = nil
	if textFirst() and box:IsFocused() and UserInputService.OnScreenKeyboardVisible then
		-- from the whole screen's top; AbsolutePosition counts from under the top bar
		keyTop = UserInputService.OnScreenKeyboardPosition.Y - GuiService:GetGuiInset().Y - KEY_BAR
	end
	local edges = 2 * NOTE_EDGE * scale
	local least = box.TextSize * scale + edges
	local seen = FeedbackRules.seenAbove(holder.AbsolutePosition.Y, high, keyTop, least)
	local past = math.max(0, box.TextBounds.Y + edges - seen) -- real px of the text that do not fit
	holder.CanvasSize =
		UDim2.fromOffset(0, if past > 0 then math.ceil((high + past) / scale) else 0)
	if box:IsFocused() and box.CursorPosition > #box.Text then
		holder.CanvasPosition = Vector2.new(0, past)
	end
end

local function redraw()
	local p = parts
	if p == nil then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	-- (phoneFill, issue 3239) wider on a phone, the four choices in one row, and the window is then drawn larger
	local width, phone =
		Window.phoneWidth(p.window, math.min(s.width, Kit.screenWidth(scale) - SCREEN_MARGIN))
	local typing = textFirst()
	local perRow = if phone or typing then #FeedbackRules.CHOICES else 2
	local lines = math.ceil(#FeedbackRules.CHOICES / perRow)
	Window.fit(p.window, width, s.band, s.title, s.badge, if short then SHORT_SHIFT else nil)
	local pad = UDim.new(0, s.pad)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		pad, pad, UDim.new(0, s.pad + 2), pad
	local tap = math.ceil(MIN_TAP / scale)
	local pics = LiveFlags.isOn(FeedbackCard.PICS_FLAG)
	local rowHeight = math.max(s.choice, tap, if pics then s.picture + PIC_ROOM else 0)
	p.grid.Size = UDim2.new(1, 0, 0, rowHeight * lines + 10 * (lines - 1))
	for index, id in FeedbackRules.CHOICES do
		local button = p.choices[id]
		if button then
			local column = (index - 1) % perRow
			local row = (index - 1) // perRow
			-- `perRow` across with 10 px between them
			button.Size = UDim2.new(1 / perRow, -10 * (perRow - 1) / perRow, 0, rowHeight)
			button.Position =
				UDim2.new(column / perRow, column * 10 / perRow, 0, row * (rowHeight + 10))
			button.TextSize = if typing then s.tagText else s.choiceText
			picture(button, id, pics, s)
			button.BackgroundColor3 = if picked == id then PICKED else Kit.WHITE
			local edge = button:FindFirstChildOfClass("UIStroke") :: UIStroke?
			if edge then
				edge.Thickness = if picked == id then 4 else 3
				edge.Color = if picked == id then Kit.GOLD_INK else Kit.INK
			end
		end
	end
	p.holder.LayoutOrder, p.grid.LayoutOrder = if typing then 1 else 2, if typing then 2 else 1
	p.box.TextEditable = not (typing and full)
	local boxHigh = math.max(if typing then s.bigBox else s.box, tap)
	p.holder.Size = UDim2.new(1, 0, 0, boxHigh)
	keepLineSeen(p.holder, p.box)
	p.box.TextSize = s.boxText
	p.box.PlaceholderText = if not typing
		then PlainWordsRules.now(FeedbackCard.HINT) -- each time the card is laid out, so it follows the switch
		elseif full then FeedbackCard.FULL
		else FeedbackCard.ASKS[picked or ""] or FeedbackCard.ASK
	-- the box is taller than it looks, so a gamepad's way past it is set by hand
	local first = p.choices[FeedbackRules.CHOICES[1]]
	p.box.NextSelectionDown = if typing then first else p.send
	p.send.NextSelectionUp = if typing then first else p.box
	if typing then
		for _, button in p.choices do
			button.NextSelectionUp, button.NextSelectionDown = p.box, p.send
		end
	end
	p.send.Size = UDim2.new(1, 0, 0, math.max(s.button, tap))
	p.send.TextSize = s.text
	if LiveFlags.isOn("feedbackSendPics") then
		-- (feedbackSendPics, issue 4268, off by default) a tick on Send
		ButtonPic.set(p.send, "Check", ButtonPic.side(math.max(s.button, tap)))
	end
	local canSend = ready(p)
	lit = canSend
	local gradient = p.send:FindFirstChildOfClass("UIGradient") :: UIGradient?
	if gradient then
		gradient.Color = if canSend
			then ColorSequence.new(GREEN_TOP, GREEN_BOTTOM)
			else ColorSequence.new(GREY_TOP, GREY_BOTTOM)
	end
	p.send.Active = canSend or typing -- (feedbackText) a tap with nothing typed goes to the box
	p.send.AutoButtonColor = canSend
end

-- Keeps the note to FeedbackRules.noteMax characters (bytes, as the server counts) without splitting a letter.
local function tidy(box: TextBox)
	local text = box.Text
	local most = FeedbackRules.noteMax(LiveFlags.isOn)
	if #text <= most then
		return
	end
	local cut = string.sub(text, 1, most)
	while #cut > 0 and utf8.len(cut) == nil do
		cut = string.sub(cut, 1, #cut - 1)
	end
	box.Text = cut
end

local function clear()
	picked = nil
	local p = parts
	if p then
		p.box.Text = ""
	end
	redraw()
end

function FeedbackCard.reset()
	if textFirst() then
		redraw() -- what was typed and not sent stays
	else
		clear()
	end
end

function FeedbackCard.setFull(now: boolean)
	if full ~= now then
		full = now
		redraw()
	end
end

-- (feedbackWalkUp, issue 2418) The cursor in the note, while the card shows and nothing else has the keyboard.
function FeedbackCard.focus()
	local p = parts
	if
		p == nil
		or not p.window.layer.Visible
		or not p.box.TextEditable
		or UserInputService:GetFocusedTextBox() ~= nil
	then
		return
	end
	p.box:CaptureFocus()
end

function FeedbackCard.picked(): string?
	return picked
end

function FeedbackCard.pick(id: string)
	if FeedbackCard.WORDS[id] then
		picked = id
		redraw()
	end
end

function FeedbackCard.onSend(fn: (choice: string, note: string) -> ())
	table.insert(sendListeners, fn)
end

local function send()
	local p = parts
	local choice = picked
	if p == nil then
		return
	elseif not ready(p) then
		if textFirst() then
			FeedbackCard.focus()
		end
		return
	end
	local note = p.box.Text
	p.window.layer.Visible = false
	for _, listener in sendListeners do
		task.spawn(listener, choice or FeedbackRules.NO_CHOICE, note)
	end
	clear()
end

function FeedbackCard.build(root: Instance): Frame
	local window = Window.new(FeedbackCard.WINDOW, FeedbackCard.TITLE, "Heart", root)
	window.close.Activated:Connect(function()
		window.layer.Visible = false
	end)

	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.Padding = UDim.new(0, 12)
	stack.Parent = window.body

	local grid = Instance.new("Frame")
	grid.Name = "Choices"
	grid.LayoutOrder = 1
	grid.BackgroundTransparency = 1
	grid.Parent = window.body
	local choices: { [string]: TextButton } = {}
	for _, id in FeedbackRules.CHOICES do
		local button = Instance.new("TextButton")
		button.Name = `Choice_{id}`
		button.AutoButtonColor = true
		button.BackgroundColor3 = Kit.WHITE
		button.Font = Kit.FONT
		button.TextColor3 = Kit.INK
		button.Text = FeedbackCard.WORDS[id] or id
		button.TextWrapped = true
		Kit.minText(button)
		Kit.corner(button, UDim.new(0, 16))
		local edge = Kit.stroke(button, 3)
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		button.Parent = grid
		button.Activated:Connect(function()
			if textFirst() and picked == id then
				picked = nil -- an optional tag comes off again
				redraw()
				return
			end
			FeedbackCard.pick(id)
			local p = parts
			if p and textFirst() and not ready(p) then
				FeedbackCard.focus()
			end
		end)
		choices[id] = button
	end

	-- a text longer than the box scrolls in it (Roblox's largest text on a small phone)
	local holder = Instance.new("ScrollingFrame")
	holder.Name = "NoteHolder"
	holder.LayoutOrder = 2
	holder.BackgroundColor3 = Kit.WHITE
	holder.BorderSizePixel = 0
	holder.CanvasSize = UDim2.new()
	holder.ScrollingDirection = Enum.ScrollingDirection.Y
	holder.ScrollBarThickness = 6
	holder.ScrollBarImageColor3 = Kit.INK_SOFT
	holder.Selectable = false -- a gamepad goes to the box itself
	holder:SetAttribute(Window.FOLLOWS_ATTR, true) -- the window never trims or grows it
	Kit.corner(holder, UDim.new(0, 14))
	local boxEdge = Kit.stroke(holder, 3)
	boxEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	holder.Parent = window.body

	local box = Instance.new("TextBox")
	box.Name = "Note"
	box.Size = UDim2.new(1, 0, 0, NOTE_TALL)
	box.BackgroundTransparency = 1
	box.ClearTextOnFocus = false
	box.MultiLine = true
	box.TextWrapped = true
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.TextYAlignment = Enum.TextYAlignment.Top
	box.FontFace = Kit.BODY_FACE
	box.TextColor3 = Kit.INK
	box.PlaceholderText = PlainWordsRules.now(FeedbackCard.HINT)
	box.PlaceholderColor3 = Kit.INK_SOFT
	box.Text = ""
	local boxPad = Instance.new("UIPadding")
	boxPad.PaddingLeft, boxPad.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	boxPad.PaddingTop, boxPad.PaddingBottom = UDim.new(0, NOTE_EDGE), UDim.new(0, NOTE_EDGE)
	boxPad.Parent = box
	box.Parent = holder
	-- a gamepad's ring follows the box's real height, far past the card, so the holder's own edge turns gold instead
	local noRing = Instance.new("Frame")
	noRing.BackgroundTransparency = 1
	box.SelectionImageObject = noRing
	local edgeInk, edgeWide = boxEdge.Color, boxEdge.Thickness
	box.SelectionGained:Connect(function()
		edgeInk, edgeWide = boxEdge.Color, boxEdge.Thickness
		boxEdge.Color, boxEdge.Thickness = GamepadNav.RING, GamepadNav.RING_PX
	end)
	box.SelectionLost:Connect(function()
		boxEdge.Color, boxEdge.Thickness = edgeInk, edgeWide
	end)
	local function follow()
		keepLineSeen(holder, box)
	end
	box:GetPropertyChangedSignal("TextBounds"):Connect(follow)
	box:GetPropertyChangedSignal("CursorPosition"):Connect(follow)
	box.Focused:Connect(follow)
	box.FocusLost:Connect(follow)
	holder:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(follow) -- the canvas has its new length now
	UserInputService:GetPropertyChangedSignal("OnScreenKeyboardVisible"):Connect(follow)
	UserInputService:GetPropertyChangedSignal("OnScreenKeyboardPosition"):Connect(follow)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		tidy(box)
		local p = parts
		if p and textFirst() and ready(p) ~= lit then
			redraw()
		end
	end)

	local sendButton = Window.button("Send", "Send", window.body, GREY_TOP, GREY_BOTTOM)
	sendButton.LayoutOrder = 3
	sendButton.Activated:Connect(function()
		send()
	end)

	parts = {
		window = window,
		pad = pad,
		grid = grid,
		choices = choices,
		holder = holder,
		box = box,
		send = sendButton,
	}
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.layer.Visible then
			redraw()
		end
	end)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FeedbackRules.TEXT_FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FeedbackRules.FLAG)
		:Connect(function()
			if not LiveFlags.isOn(FeedbackRules.FLAG) then
				window.layer.Visible = false
			end
		end)
	Window.onTextSize(window.layer, redraw)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	redraw()
	return window.layer
end

return FeedbackCard
