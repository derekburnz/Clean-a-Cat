--!strict
-- LockLook (switch lockDark, issue 2601; Derek 2026-12-09: "make things that are locked darkened more so it actually
-- looks locked and not purchasable"). One look for a locked row or card in any menu, so a kid sees "not yet" from the
-- picture alone: a dark ink shade over the whole card, a big lock on the white round over the item's picture, and
-- what opens it (the pictures, or the spa tier's number on a WHITE disc, never the gold one that read as a coin price)
-- lifted bright above the shade. Off: each menu's own lighter grey, as before.
--
--   LockLook.on()                          the switch
--   LockLook.shade(card, radius)           the dark shade over `card` (under the lifted pieces)
--   LockLook.lift(gui)                     puts a piece above the shade
--   LockLook.bigLock(parent, side, center) the lock on a white round, `side` design px, centred at `center`
--   LockLook.see()                         the shade's transparency: darker with lockTierText on
--   LockLook.wordsOn()                     the switch lockTierText (needs lockDark on)
--   LockLook.words(parent, text, size)     (lockTierText) one white line with an ink outline above the shade
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local LockWordsRules = require(Shared:WaitForChild("LockWordsRules"))
local PlainWordsRules = require(Shared:WaitForChild("PlainWordsRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local LockLook = {}

LockLook.FLAG = "lockDark"
LockLook.COVER_FLAG = "lockCover" -- (issue 4459) the shade reaches the card's own edges
LockLook.SHADE = Color3.fromHex("2B1B3D") -- the ink, so it darkens the white and pink theme without greying it
LockLook.SHADE_SEE = 0.42 -- the shade's transparency: the item still shows, plainly not ready
LockLook.TIER_FILL = Color3.fromHex("FFFFFF") -- the "opens at tier N" disc on a locked row
local SHADE_Z = 20
local LIFT_Z = 21

function LockLook.on(): boolean
	return LiveFlags.isOn(LockLook.FLAG)
end

-- (lockTierText, issue 2786) the words over the shade
function LockLook.wordsOn(): boolean
	return LockLook.on() and LiveFlags.isOn(LockWordsRules.FLAG)
end

-- How see-through the shade is: dark enough for white words with lockTierText on, lockDark's own otherwise.
function LockLook.see(): number
	return if LockLook.wordsOn() then LockWordsRules.SHADE_SEE else LockLook.SHADE_SEE
end

function LockLook.shade(card: GuiObject, radius: number): Frame
	local shade = Instance.new("Frame")
	shade.Name = "LockShade"
	shade.BorderSizePixel = 0
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = LockLook.SHADE
	shade.BackgroundTransparency = LockLook.see()
	shade.ZIndex = SHADE_Z
	shade.Active = false
	local pad = card:FindFirstChildOfClass("UIPadding")
	if pad and LiveFlags.isOn(LockLook.COVER_FLAG) then
		-- (lockCover) the card's padding pulls its children in, so the shade left a pale strip at both ends of the card
		local left, right, top, bottom =
			pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom
		shade.Position = UDim2.fromOffset(-left.Offset, -top.Offset)
		shade.Size = UDim2.new(1, left.Offset + right.Offset, 1, top.Offset + bottom.Offset)
	end
	Kit.corner(shade, UDim.new(0, radius))
	shade.Parent = card
	return shade
end

function LockLook.lift(gui: GuiObject)
	gui.ZIndex = LIFT_Z
end

function LockLook.bigLock(parent: GuiObject, side: number, center: UDim2): Frame
	local round = Instance.new("Frame")
	round.Name = "BigLock"
	round.AnchorPoint = Vector2.new(0.5, 0.5)
	round.Position = center
	round.Size = UDim2.fromOffset(side, side)
	round.BackgroundColor3 = Kit.WHITE
	round.BorderSizePixel = 0
	round.ZIndex = LIFT_Z
	Kit.corner(round, UDim.new(0.5, 0))
	Kit.stroke(round, 3)
	local art = Instance.new("Frame")
	art.Name = "Art"
	art.BackgroundTransparency = 1
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	art.Size = UDim2.fromScale(0.72, 0.72)
	art.Parent = round
	Icons.draw("Lock", art)
	round.Parent = parent
	return round
end

-- (lockTierText, issue 2786) One short line over a locked row or card: white Fredoka with an ink outline, centred,
-- up to two lines, at most `size` design px and shrinking to fit its box (never under the screens' floor). The
-- caller sizes and places it. "Tier" reads "Level" with plainWords, as everywhere else.
local MIN_WORDS = 14 -- design px: the floor while shrinking to fit a small card
function LockLook.words(parent: GuiObject, text: string, size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = "LockWords"
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.Text = PlainWordsRules.wordsNow(text)
	label.TextColor3 = Kit.WHITE
	label.TextWrapped = true
	label.TextScaled = true
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.ZIndex = LIFT_Z
	label.Active = false
	local outline = Kit.stroke(label, 3)
	outline.Color = Kit.INK
	-- TextScaled works in screen px: the limits take the screen scale, as Kit.shrinkToFit does
	local scale = Kit.screenScale()
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = math.min(MIN_WORDS, size) * scale
	limit.MaxTextSize = size * scale
	limit.Parent = label
	label.Parent = parent
	return label
end

return LockLook
