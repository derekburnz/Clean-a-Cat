--!strict
-- GroupGiftCard (issue 4748, switch groupGift; Derek 2026-12-27: "when they click tell to join group + like game for
-- rewards like here"): what a tap on the group's FREE gift opens (HUD/GroupGiftTile). A bright panel with "Join our
-- group for free gifts!", the open gift crate poking out over the top left corner and the red X over the top right;
-- under the title what a join gives, in a row with a plus between, each a big picture with its amount; one big green
-- Claim that hangs half over the bottom edge.
-- The gift is for the join alone. The like is a kind ask on its own line with a heart (the image check allows no hand
-- picture, so not a thumbs up), and nothing says it is needed or paid (GroupGiftRules).
--   GroupGiftCard.build(root)      makes the window once and returns its layer (UI registers it as windows.GroupGift)
--   GroupGiftCard.set(rewards)     what a join gives now (GroupGiftRules.rewards)
--   GroupGiftCard.note(note)       "checking" or "notYet" in the like's place; nil brings the like back
--   GroupGiftCard.onClaim(fn)      fn() on a tap of Claim; the controller opens Roblox's join prompt
-- It never opens by itself, and closing it changes nothing: only the X beside the gift on the screen is a no.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GroupGiftRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GroupGiftRules"))

local ButtonPic = require(script.Parent:WaitForChild("ButtonPic"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Window = require(script.Parent:WaitForChild("Window"))

local GroupGiftCard = {}

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local PANEL_TOP, PANEL_BOTTOM = Color3.fromHex("FFFFFF"), Color3.fromHex("FFA3C8")
local WARN = Color3.fromHex("B3263C")
local LOVE = Color3.fromHex("FF6B94")

-- Design px where the card has all the room it asks for; on a shorter screen every one of them is drawn smaller by the
-- same share (sizes), so a phone keeps the look with pictures as big as its screen holds.
local FULL = table.freeze({
	width = 660,
	pad = 16,
	title = 44,
	crate = 156,
	picture = 144,
	says = 34,
	plus = 46,
	like = 26,
	gap = 8,
	claim = 78,
	claimWide = 280,
	claimWords = 40,
})
type Sizes = typeof(FULL)
local FULL_ROOM = 462 -- design px under the top bar that the full card and the crate over its corner need
local LEAST = 0.76 -- a card on the shortest phone (a Galaxy A06)
local LEAST_PICTURE = 72
local TAP = 46 -- real px: the Claim's least height
local SIDE = 44 -- design px free beside the card: the crate and the X stand out over its corners
local POKE = 34 -- design px the crate stands out past the corner, to the left and above
local OVER = 8 -- design px an amount covers of its picture's foot
local HANG = 0.5 -- of the Claim's height under the panel's bottom edge
local RIM = 6 -- design px kept under the hanging Claim for its outline

type Cell = { box: Frame, picture: Frame, says: TextLabel, plus: TextLabel, drawn: string }

local window: Window.Window? = nil
local panel: Frame? = nil
local crate: Frame? = nil
local titles: { TextLabel } = {}
local cells: { Cell } = {}
local likeRow: Frame? = nil
local heart: Frame? = nil
local likeWords: TextLabel? = nil
local claim: TextButton? = nil
local shown: { GroupGiftRules.Reward } = {}
local noted: GroupGiftRules.Note? = nil
local claimListeners: { () -> () } = {}

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function sizes(room: number, scale: number): Sizes
	local share = math.clamp(room / FULL_ROOM, LEAST, 1)
	local s: { [string]: number } = {}
	for name, size in FULL :: any do
		s[name] = math.floor(size * share)
	end
	s.claim = math.max(s.claim, math.ceil(TAP / scale))
	return s :: any
end

local function drawNote(s: Sizes)
	local words, love = likeWords, heart
	if words == nil or love == nil then
		return
	end
	local note = noted
	love.Visible = note == nil
	love.Size = UDim2.fromOffset(s.like + 4, s.like + 4)
	words.Text = if note then GroupGiftRules.NOTES[note] else GroupGiftRules.LIKE
	words.TextColor3 = if note == "notYet" then WARN else Kit.INK
	words.TextSize = s.like
end

local function redraw()
	local w, back, box, button, like = window, panel, crate, claim, likeRow
	if w == nil or back == nil or box == nil or button == nil or like == nil then
		return
	end
	local scale = Kit.screenScale()
	local camera = Workspace.CurrentCamera
	local screen = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local room = (screen.Y - GuiService:GetGuiInset().Y) / scale
	local s = sizes(room, scale)
	local width = math.min(s.width, math.floor(screen.X / scale) - SIDE * 2)
	Window.fit(w, width, 0, 1, 1)
	w.band.Visible, w.badge.Visible = false, false

	local corner = s.crate - POKE -- how far the crate comes into the card
	box.Size = UDim2.fromOffset(s.crate, s.crate)
	box.Position = UDim2.fromOffset(-POKE, -POKE)
	local y = s.pad
	for index, line in titles do
		line.TextSize = s.title
		Kit.keepSmall(line, s.title) -- big already: with Roblox's bigger text the amounts and the like take the room
		local high = s.title + 4
		line.Position = UDim2.new(0.5, 0, 0, y + (index - 1) * high)
		line.Size = UDim2.fromOffset(width - corner * 2, high)
		if index == #titles then
			y += high * #titles
		end
	end
	y += s.gap

	local count = math.max(#shown, 1)
	local cell = math.floor((width - s.pad * 2 - s.plus * (count - 1)) / count)
	cell = math.min(cell, s.picture + 60)
	local saysSize = s.says
	for _, reward in shown do
		saysSize = math.min(saysSize, Kit.fitWide(reward.says, s.says, cell)) -- one size for the row
	end
	local saysHigh = math.ceil(Kit.drawnSize(saysSize)) + 4
	local likeHigh = math.ceil(Kit.drawnSize(s.like)) + 4
	-- the pictures give way where bigger words need the room, so the Claim stays on the screen
	local under = saysHigh - OVER + likeHigh + s.gap * 2 + s.claim + RIM
	local picture = math.min(s.picture, cell, math.max(LEAST_PICTURE, room - POKE - y - under))
	local left = (width - cell * count - s.plus * (count - 1)) / 2
	for index, c in cells do
		local reward = shown[index]
		c.box.Visible = reward ~= nil
		c.plus.Visible = shown[index + 1] ~= nil
		if reward then
			c.box.Position = UDim2.fromOffset(left + (index - 1) * (cell + s.plus), y)
			c.box.Size = UDim2.fromOffset(cell, picture - OVER + saysHigh)
			c.picture.Size = UDim2.fromOffset(picture, picture)
			if c.drawn ~= reward.icon then
				c.drawn = reward.icon
				c.picture:ClearAllChildren()
				Icons.draw(reward.icon, c.picture)
			end
			c.says.Text = reward.says
			c.says.TextSize = saysSize
			c.plus.TextSize = s.plus
			c.plus.Position = UDim2.new(1, s.plus / 2, 0, picture / 2)
		end
	end
	y += picture - OVER + saysHigh + s.gap

	like.Position = UDim2.fromOffset(0, y)
	like.Size = UDim2.new(1, 0, 0, likeHigh)
	drawNote(s)
	y += likeHigh + s.gap

	button.Position = UDim2.new(0.5, 0, 0, y)
	button.Size = UDim2.fromOffset(s.claimWide, s.claim)
	button.TextSize = s.claimWords
	ButtonPic.set(button, "Friends", s.claim - 26)
	w.body.AutomaticSize = Enum.AutomaticSize.None
	w.body.Size = UDim2.new(1, 0, 0, y + s.claim + RIM)
	back.Size = UDim2.new(1, 0, 0, y + math.floor(s.claim * (1 - HANG)))
end

function GroupGiftCard.set(rewards: { GroupGiftRules.Reward })
	shown = rewards
	redraw()
end

function GroupGiftCard.note(note: GroupGiftRules.Note?)
	noted = note
	redraw()
end

function GroupGiftCard.onClaim(fn: () -> ())
	table.insert(claimListeners, fn)
end

function GroupGiftCard.build(root: Instance): Frame
	local w = Window.new(GroupGiftRules.WINDOW, "", GroupGiftRules.ICON, root)
	window = w
	w.close.Activated:Connect(function()
		w.layer.Visible = false
	end)
	-- The window's card holds the hanging Claim too, so placement keeps all of it on the screen; what is seen as the
	-- card is the panel inside it, which ends at the Claim's middle.
	w.card.BackgroundTransparency = 1
	local edge = w.card:FindFirstChildOfClass("UIStroke") :: UIStroke?
	if edge then
		edge.Enabled = false
	end
	local back = frame("Panel", w.card)
	back.BackgroundTransparency = 0
	back.BackgroundColor3 = Kit.WHITE
	back.ZIndex = 0
	Kit.corner(back, UDim.new(0, 26))
	Kit.stroke(back, 5)
	local tint = Instance.new("UIGradient")
	tint.Rotation = 90
	tint.Color = ColorSequence.new(PANEL_TOP, PANEL_BOTTOM)
	tint.Parent = back
	panel = back

	for index, text in GroupGiftRules.TITLE do
		local line = Kit.outlined(`Title{index}`, w.body)
		line.AutomaticSize = Enum.AutomaticSize.None
		line.AnchorPoint = Vector2.new(0.5, 0)
		line.Text = text
		titles[index] = line
	end
	for index = 1, 3 do
		local box = frame(`Reward{index}`, w.body)
		local picture = frame("Picture", box)
		picture.AnchorPoint = Vector2.new(0.5, 0)
		picture.Position = UDim2.fromScale(0.5, 0)
		local says = Kit.outlined("Says", box)
		says.AnchorPoint = Vector2.new(0.5, 1)
		says.Position = UDim2.fromScale(0.5, 1)
		says.ZIndex = 2
		local plus = Kit.outlined("Plus", box)
		plus.AnchorPoint = Vector2.new(0.5, 0.5)
		plus.Text = "+"
		cells[index] = { box = box, picture = picture, says = says, plus = plus, drawn = "" }
	end

	local like = frame("Like", w.body)
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.HorizontalAlignment = Enum.HorizontalAlignment.Center
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Padding = UDim.new(0, 8)
	row.Parent = like
	likeRow = like
	local love = frame("Heart", like)
	love.LayoutOrder = 1
	local pic = Icons.draw("Heart", love)
	if pic:IsA("ImageLabel") then
		(pic :: ImageLabel).ImageColor3 = LOVE -- the picture is a pale heart; on the pink it reads as grey
	end
	heart = love
	local words = Instance.new("TextLabel")
	words.Name = "Words"
	words.LayoutOrder = 2
	words.BackgroundTransparency = 1
	words.Font = Kit.FONT
	words.AutomaticSize = Enum.AutomaticSize.XY
	words.Size = UDim2.fromOffset(0, 0)
	Kit.minText(words)
	words.Parent = like
	likeWords = words

	local button = Window.button("Claim", GroupGiftRules.CLAIM, w.body, GREEN_TOP, GREEN_BOTTOM)
	button.AnchorPoint = Vector2.new(0.5, 0)
	button:SetAttribute("Says", "Claim: join our group")
	button.Activated:Connect(function()
		for _, fn in claimListeners do
			task.spawn(fn)
		end
	end)
	claim = button

	local box = frame("Crate", w.card)
	box.ZIndex = 2
	Icons.draw(GroupGiftRules.ICON, box)
	crate = box

	Window.beforeOpen(w, redraw)
	Comfort.onTextScaleChanged(redraw)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	redraw()
	return w.layer
end

return GroupGiftCard
