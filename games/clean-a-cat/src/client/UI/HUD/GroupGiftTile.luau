--!strict
-- GroupGiftTile (issue 4748, switch groupGift; Derek 2026-12-27: "the popup for join group thats on screen needs a rework
-- also its jut a terribly ugly looking white box", "promise the free reward"): the group's gift on the screen with no
-- box round it. An open gift crate heaped with coins and little crates on a soft glow, FREE in fat green letters over
-- its foot, and a small red X beside it. The whole picture is the tap; it opens the reward card (UI/GroupGiftCard).
-- HUD/GroupTile owns it: when it shows, where it stands and what its taps do. Nothing here moves by itself.
--   GroupGiftTile.build(open, no)    the piece, hidden, with its two taps -> { card, scale, tap }
--   GroupGiftTile.lay(tile, scale, small) -> height   sizes for the screen; small: beside the 2x money on a phone
-- (groupGiftClear, issue 4981) On phones and tablets it is low enough to stand above the goal card, right beside the
-- coins (HUD/OfferStack puts it there by its height): left of the goal card it lay over the front customer's heart bar.
-- (groupGiftPress, issue 5031) A press squashes the picture and the red dot, not their taps: a tap on the gift's foot was
-- outside the shrunk button when the finger lifted, and did nothing.
-- (groupGiftTap, issue 4992) The X's tap starts right of the picture: a tap on the gift's edge said no for good.
local UserInputService = game:GetService("UserInputService")

local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))
local Motion = require(script.Parent.Parent:WaitForChild("Motion"))
local TextRoom = require(script.Parent.Parent:WaitForChild("TextRoom"))

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GroupGiftRules = require(Shared:WaitForChild("GroupGiftRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OfferBesideRules = require(Shared:WaitForChild("OfferBesideRules"))

local GroupGiftTile = {}

export type Tile = {
	card: Frame,
	scale: UIScale,
	tap: TextButton,
	glow: Frame,
	picture: Frame,
	word: TextLabel,
	close: TextButton,
	dot: Frame,
}

-- design px. `side` is the room right of the picture that the X stands in; FREE covers `over` of the picture's foot.
type Sizes = { picture: number, word: number, side: number, over: number, dot: number }
local FULL: Sizes = { picture = 132, word = 44, side = 20, over = 14, dot = 30 }
local SMALL: Sizes = { picture = 108, word = 38, side = 16, over = 12, dot = 28 }

-- (groupGiftClear) On a phone and on a tablet; their height, the words' outline counted, fits over the goal card. The X
-- stands further out, so its tap stays off the gift's middle.
local LOW: Sizes = { picture = 84, word = 32, side = 34, over = 28, dot = 28 }
-- (groupGiftTap) LOW with the X's whole tap beside it: smaller, or it reached the front customer on a 667 px phone
local LOW_TAP: Sizes = { picture = 76, word = 30, side = 34, over = 24, dot = 28 }
local LOW_WIDE: Sizes = { picture = 92, word = 36, side = 32, over = 30, dot = 30 }

local TAP = 46 -- real px: the least tap either way
local TAP_BESIDE = 44 -- (groupGiftTap) the same, so the gift stands no further to the left than it must
local DOT_GAP = 6 -- design px (groupGiftTap) from the picture to the X
local OUT = 6 -- design px the X's tap reaches past the piece's corner, away from the gift
local GREEN = Color3.fromHex("7BE85A")
local GLOW = Color3.fromHex("C9FFB0")
local RED = Color3.fromHex("E0475B")
-- The soft glow: round layers, each a little smaller than the one under it, so it fades out toward its edge.
local GLOW_LAYERS = { 1.08, 0.99, 0.9, 0.81, 0.72, 0.63 }
local GLOW_SEE = 0.86

function GroupGiftTile.build(open: () -> (), no: () -> ()): Tile
	local card = Instance.new("Frame")
	card.Name = "GroupGiftTile"
	card.AnchorPoint = Vector2.new(1, 0)
	card.BackgroundTransparency = 1
	card.LayoutOrder = 9 -- the corner, as the white tile
	card.Visible = false
	local scale = Instance.new("UIScale")
	scale.Name = "HudScale"
	scale.Parent = card
	TextRoom.hold(card, true) -- FREE keeps its size with Roblox's bigger text: grown, it hid the gift

	local tap = Instance.new("TextButton")
	tap.Name = "Open"
	tap.Text = ""
	tap.AutoButtonColor = false
	tap.BackgroundTransparency = 1
	tap:SetAttribute("Says", "Free gift for joining our group")
	tap.Parent = card
	local body = Instance.new("Frame") -- all that is drawn of it: a press squashes this about its middle
	body.Name = "Body"
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = UDim2.fromScale(0.5, 0.5)
	body.Size = UDim2.fromScale(1, 1)
	body.BackgroundTransparency = 1
	body.Parent = tap
	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.BackgroundTransparency = 1
	for _, share in GLOW_LAYERS do
		local layer = Instance.new("Frame")
		layer.Name = "Layer"
		layer.AnchorPoint = Vector2.new(0.5, 0.5)
		layer.Position = UDim2.fromScale(0.5, 0.5)
		layer.Size = UDim2.fromScale(share, share)
		layer.BackgroundColor3 = GLOW
		layer.BackgroundTransparency = GLOW_SEE
		layer.BorderSizePixel = 0
		Kit.corner(layer, UDim.new(0.5, 0))
		layer.Parent = glow
	end
	glow.Parent = body
	local picture = Instance.new("Frame")
	picture.Name = "Picture"
	picture.BackgroundTransparency = 1
	picture.ZIndex = 2
	picture.Parent = body
	Icons.draw(GroupGiftRules.ICON, picture)
	local word = Kit.outlined("Free", body)
	word.Text = GroupGiftRules.FREE
	word.TextColor3 = GREEN
	word.AnchorPoint = Vector2.new(0.5, 1)
	word.ZIndex = 3
	Motion.press(tap, function()
		return if LiveFlags.isOn(GroupGiftRules.PRESS_FLAG) then body else tap
	end)

	local close = Instance.new("TextButton")
	close.Name = "No"
	close.Text = ""
	close.AutoButtonColor = false
	close.BackgroundTransparency = 1
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, OUT, 0, -OUT)
	close.ZIndex = 4
	close:SetAttribute("Says", "No thanks")
	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.BackgroundColor3 = RED
	Kit.corner(dot, UDim.new(0.5, 0))
	Kit.stroke(dot, 3)
	local mark = Instance.new("TextLabel")
	mark.Name = "X"
	mark.BackgroundTransparency = 1
	mark.Font = Kit.FONT
	mark.Text = "X"
	mark.TextColor3 = Kit.WHITE
	mark.TextSize = 20
	mark.Size = UDim2.fromScale(1, 1)
	Kit.minText(mark)
	mark.Parent = dot
	dot.Parent = close
	close.Parent = card
	Motion.press(close, function()
		return if LiveFlags.isOn(GroupGiftRules.PRESS_FLAG) then dot else close
	end)

	tap.Activated:Connect(function()
		open()
	end)
	close.Activated:Connect(function()
		no()
	end)
	return {
		card = card,
		scale = scale,
		tap = tap,
		glow = glow,
		picture = picture,
		word = word,
		close = close,
		dot = dot,
	}
end

local function sizes(small: boolean): Sizes
	if LiveFlags.isOn(GroupGiftRules.CLEAR_FLAG) then
		local _, short = Kit.screenScale()
		if OfferBesideRules.on(LiveFlags.isOn, short, UserInputService.TouchEnabled) then
			if not short then
				return LOW_WIDE
			end
			return if LiveFlags.isOn(GroupGiftRules.TAP_FLAG) then LOW_TAP else LOW
		end
	end
	return if small then SMALL else FULL
end

function GroupGiftTile.lay(tile: Tile, scale: number, small: boolean): number
	local s = sizes(small)
	local beside = LiveFlags.isOn(GroupGiftRules.TAP_FLAG)
	local close = math.max(40, math.ceil((if beside then TAP_BESIDE else TAP) / scale))
	-- 1 px between the picture and the tap
	local width = s.picture + (if beside then 1 + close - OUT else s.side)
	local height = s.picture - s.over + s.word
	tile.card.Size = UDim2.fromOffset(width, height)
	tile.tap.Size = UDim2.fromScale(1, 1)
	tile.picture.Size = UDim2.fromOffset(s.picture, s.picture)
	tile.glow.Size = UDim2.fromOffset(s.picture, s.picture)
	tile.glow.Position = UDim2.fromOffset(s.picture / 2, s.picture / 2)
	tile.word.TextSize = s.word
	Kit.keepSmall(tile.word, s.word)
	tile.word.Position = UDim2.new(0, s.picture / 2, 1, 0)
	tile.close.Size = UDim2.fromOffset(close, close)
	tile.dot.Size = UDim2.fromOffset(s.dot, s.dot)
	tile.dot.Position = if beside
		then UDim2.fromOffset(DOT_GAP + s.dot / 2, OUT + s.dot / 2) -- by the gift, not at its tap's far end
		else UDim2.new(1, -OUT - s.dot / 2, 0, OUT + s.dot / 2)
	return height
end

return GroupGiftTile
