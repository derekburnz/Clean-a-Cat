--!strict
-- StarterStack (switch starterStack, issue 4747; Derek 2026-12-27: "make the starter pack similar to this game how it
-- does it, shows a stack of a couple of the items together with a rainbow on the robux to sell it well"): the Starter
-- Pack's offer on the screen with no box: the things the pack holds in one pile with thick dark outlines on a soft
-- glow, the time left across the top, the Robux price in moving rainbow colours across the bottom (UI/Rainbow).
-- HUD/StarterAd owns it: when it shows, what it says and what its taps do. It stands where the group's FREE gift
-- stands (OfferStack.stand): left of the 2x money on a phone and a tablet, else at the right edge under the goal card.
--   StarterStack.build(root, buy, info)   the pile, hidden; buy(input) on a tap of it, info() on a tap of its "i"
--   StarterStack.show(view)               what to show, or nil to hide it
--   StarterStack.setTime(text)            the time alone, each second
--   StarterStack.stacked()                whether it stands with the offer tiles on this screen
--   StarterStack.card()                   the whole piece while it is on screen, else nil
--   StarterStack.button()                 the tap that buys
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OfferBesideRules = require(Shared:WaitForChild("OfferBesideRules"))
local StarterStackRules = require(Shared:WaitForChild("StarterStackRules"))

local Comfort = require(script.Parent.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))
local OfferStack = require(script.Parent:WaitForChild("OfferStack"))
local Rainbow = require(script.Parent.Parent:WaitForChild("Rainbow"))
local StarterTitle = require(script.Parent.Parent:WaitForChild("StarterTitle"))
local TextRoom = require(script.Parent.Parent:WaitForChild("TextRoom"))

local StarterStack = {}

export type View = { pieces: { StarterStackRules.Piece }, price: number, time: string? }

local NAME = "StarterStack"
local WHO = "starter" -- its name with OfferStack.guest
local TAP = 46 -- real px: the least tap either way
local OUT = 6 -- design px the "i"'s tap reaches past the piece's corner, away from the pile
local DIP, DIP_SECONDS = 0.93, 0.12 -- a press: the picture alone, so the tap stays under the finger
local RIM = 0.022 -- the dark rim round each thing, a share of the pile's square
local RIM_INK = Color3.fromHex("1C0A14") -- tints the rim's copies of a picture: near black whatever its colours
local AROUND = 8 -- copies round a thing that make its rim
local GLOW = Color3.fromHex("D8FF78")
-- The soft glow: round layers, each a little smaller than the one under it, so it fades out toward its edge.
local GLOW_LAYERS = { 1.12, 1.02, 0.92, 0.82, 0.72, 0.62 }
local GLOW_SEE = 0.86

type Parts = {
	root: GuiObject,
	card: Frame,
	scale: UIScale,
	tap: TextButton,
	face: Frame, -- the pile and its words, what a press dips
	glow: Frame,
	pile: Frame,
	time: TextLabel,
	price: TextLabel,
	info: TextButton,
	dot: TextLabel,
	title: Frame?, -- (starterTitle) the pack's name over the pile
}
local parts: Parts? = nil -- built the first time it shows: nothing is made with the switch off
local make: (() -> Parts)? = nil
local drawn = "" -- the pictures in the pile now

-- One thing: its picture over dark copies of itself a step off all round.
local function drawPiece(piece: StarterStackRules.Piece, pile: Frame, order: number)
	local box = Instance.new("Frame")
	box.Name = piece.icon
	box.BackgroundTransparency = 1
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(piece.x, piece.y)
	box.Size = UDim2.fromScale(piece.side, piece.side)
	box.Rotation = piece.turn
	box.ZIndex = order
	local image = Icons.draw(piece.icon, box)
	if image:IsA("ImageLabel") then
		local picture = image :: ImageLabel
		picture.ZIndex = 2
		local step = RIM / piece.side
		for index = 1, AROUND do
			local angle = index * 2 * math.pi / AROUND
			local copy = Instance.new("ImageLabel")
			copy.Name = "Rim"
			copy.BackgroundTransparency = 1
			copy.Size = UDim2.fromScale(1, 1)
			copy.Position = UDim2.fromScale(math.cos(angle) * step, math.sin(angle) * step)
			copy.Image = picture.Image
			copy.ImageColor3 = RIM_INK
			copy.ScaleType = picture.ScaleType
			copy.Parent = box
		end
		-- a picture that cannot load gives way to its stand-in, and its rim goes with it
		picture.Destroying:Connect(function()
			for _, copy in box:GetChildren() do
				if copy.Name == "Rim" then
					copy:Destroy()
				end
			end
		end)
	end
	box.Parent = pile
end

local function drawPile(p: Parts, pieces: { StarterStackRules.Piece })
	local names: { string } = {}
	for _, piece in pieces do
		table.insert(names, piece.icon)
	end
	local key = table.concat(names, " ")
	if key == drawn then
		return
	end
	drawn = key
	p.pile:ClearAllChildren()
	for order, piece in pieces do
		drawPiece(piece, p.pile, order)
	end
end

-- Sizes everything for the screen; returns the piece's height in design px.
local function lay(p: Parts, s: StarterStackRules.Sizes, scale: number): number
	local head = s.head or 0
	local height = head + s.pile + s.foot
	local title = p.title
	if s.title and title == nil then
		title = StarterTitle.new(p.face, s.title, true)
		p.title = title
	end
	if title then
		title.Visible = s.title ~= nil
		if s.title then
			StarterTitle.fit(title, s.title)
			title.Position = UDim2.fromOffset(s.side // 2, 0) -- over the pile and its "i" together
		end
	end
	p.glow.Position = UDim2.fromOffset(0, head)
	p.pile.Position = UDim2.fromOffset(0, head)
	p.time.Position = UDim2.new(0.5, 0, 0, head)
	p.card.Size = UDim2.fromOffset(s.pile + s.side, height)
	p.face.Size = UDim2.fromOffset(s.pile, height)
	p.pile.Size = UDim2.fromOffset(s.pile, s.pile)
	p.time.TextSize = s.time
	Kit.keepSmall(p.time, s.time)
	p.price.TextSize = s.price
	Kit.keepSmall(p.price, s.price)
	local tap = math.max(40, math.ceil(TAP / scale))
	p.info.Size = UDim2.fromOffset(tap, tap)
	p.info.Position = UDim2.new(1, OUT, 0, head - s.up)
	p.dot.Size = UDim2.fromOffset(s.dot, s.dot)
	p.dot.Position = UDim2.new(1, -OUT, 0, s.up)
	p.dot.TextSize = math.floor(s.dot * 0.72)
	Kit.keepSmall(p.dot, p.dot.TextSize)
	return height
end

-- Whether it stands with the offer tiles (HUD/OfferStack) on this screen, not at the right edge.
function StarterStack.stacked(): boolean
	local _, short = Kit.screenScale()
	return short or OfferBesideRules.on(LiveFlags.isOn, short, UserInputService.TouchEnabled)
end

function StarterStack.setTime(text: string?)
	local p = parts
	if p then
		p.time.Visible = text ~= nil
		p.time.Text = text or ""
	end
end

function StarterStack.card(): GuiObject?
	local p = parts
	return if p and p.card.Visible then p.card else nil
end

function StarterStack.button(): TextButton?
	return if parts then parts.tap else nil
end

local function press(tap: TextButton, scale: UIScale)
	local function dip(to: number)
		if to < 1 and Comfort.reducedMotion() then
			return
		end
		TweenService:Create(
			scale,
			TweenInfo.new(DIP_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Scale = to }
		):Play()
	end
	local function pressing(input: InputObject): boolean
		local kind = input.UserInputType
		return kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1
	end
	tap.InputBegan:Connect(function(input: InputObject)
		if pressing(input) then
			dip(DIP)
		end
	end)
	tap.InputEnded:Connect(function(input: InputObject)
		if pressing(input) then
			dip(1)
		end
	end)
end

local function build(root: GuiObject, buy: (input: InputObject?) -> (), info: () -> ()): Parts
	local card = Instance.new("Frame")
	card.Name = NAME
	card.AnchorPoint = Vector2.new(1, 0)
	card.BackgroundTransparency = 1
	card.LayoutOrder = 9 -- the corner, as the group's gift
	card.Visible = false
	local scale = Instance.new("UIScale")
	scale.Name = "HudScale"
	scale.Parent = card
	TextRoom.hold(card, true) -- the time and price keep their size with Roblox's bigger text: grown, they hid the pile

	local tap = Instance.new("TextButton")
	tap.Name = "Buy"
	tap.Text = ""
	tap.AutoButtonColor = false
	tap.BackgroundTransparency = 1
	tap.Size = UDim2.fromScale(1, 1)
	tap:SetAttribute("Says", "Starter Pack")
	tap:SetAttribute("RobuxBuy", true) -- (padAdSafe) no window's first pick lands on it
	tap.Parent = card
	local face = Instance.new("Frame")
	face.Name = "Face"
	face.BackgroundTransparency = 1
	face.Parent = tap
	local dip = Instance.new("UIScale")
	dip.Name = "Press"
	dip.Parent = face
	press(tap, dip)
	-- the press keeps the middle of the pile where it is
	face.AnchorPoint = Vector2.new(0, 0.5)
	face.Position = UDim2.fromScale(0, 0.5)

	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.BackgroundTransparency = 1
	glow.Size = UDim2.fromScale(1, 1)
	glow.SizeConstraint = Enum.SizeConstraint.RelativeXX
	for _, share in GLOW_LAYERS do
		local layer = Instance.new("Frame")
		layer.Name = "Layer"
		layer.AnchorPoint = Vector2.new(0.5, 0.5)
		layer.Position = UDim2.fromScale(0.5, 0.52)
		layer.Size = UDim2.fromScale(share, share)
		layer.BackgroundColor3 = GLOW
		layer.BackgroundTransparency = GLOW_SEE
		layer.BorderSizePixel = 0
		Kit.corner(layer, UDim.new(0.5, 0))
		layer.Parent = glow
	end
	glow.Parent = face
	local pile = Instance.new("Frame")
	pile.Name = "Pile"
	pile.BackgroundTransparency = 1
	pile.ZIndex = 2
	pile.Parent = face
	local time = Kit.outlined("Time", face)
	time.AnchorPoint = Vector2.new(0.5, 0)
	time.Position = UDim2.fromScale(0.5, 0)
	time.ZIndex = 3
	local price = Kit.outlined("Price", face)
	price.AnchorPoint = Vector2.new(0.5, 1)
	price.Position = UDim2.fromScale(0.5, 1)
	price.ZIndex = 3

	local more = Instance.new("TextButton")
	more.Name = "Info"
	more.Text = ""
	more.AutoButtonColor = false
	more.BackgroundTransparency = 1
	more.AnchorPoint = Vector2.new(1, 0)
	more.ZIndex = 4
	more:SetAttribute("Says", "Starter Pack: what's inside")
	local dot = Instance.new("TextLabel")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(1, 0)
	dot.BackgroundColor3 = Kit.WHITE
	dot.Font = Kit.FONT
	dot.Text = "i"
	dot.TextColor3 = Kit.INK
	Kit.minText(dot)
	Kit.corner(dot, UDim.new(0.5, 0))
	Kit.stroke(dot, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	dot.Parent = more
	more.Parent = card

	tap.Activated:Connect(function(input: InputObject)
		buy(input)
	end)
	more.Activated:Connect(function()
		info()
	end)
	card.Parent = root
	return {
		root = root,
		card = card,
		scale = scale,
		tap = tap,
		face = face,
		glow = glow,
		pile = pile,
		time = time,
		price = price,
		info = more,
		dot = dot,
	}
end

function StarterStack.show(view: View?)
	if view == nil then
		if parts then
			parts.card.Visible = false
			OfferStack.guest(false, WHO)
		end
		return
	end
	if parts == nil and make then
		parts = make()
	end
	local p = parts
	if p == nil then
		return
	end
	local scale, short = Kit.screenScale()
	local stacked = StarterStack.stacked()
	drawPile(p, view.pieces)
	p.price.Text = StarterStackRules.price(view.price)
	StarterStack.setTime(view.time)
	Rainbow.paint(p.price, true)
	p.card.Visible = true
	OfferStack.guest(stacked, WHO)
	local high = lay(p, StarterStackRules.sizes(LiveFlags.isOn, short), scale)
	OfferStack.stand(p.root, p.card, p.scale, high, stacked)
end

function StarterStack.build(root: GuiObject, buy: (input: InputObject?) -> (), info: () -> ())
	make = function()
		return build(root, buy, info)
	end
end

return StarterStack
