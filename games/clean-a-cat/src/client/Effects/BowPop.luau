--!strict
-- BowPop: a brief NEW BOW pop when a new bow goes on the cat (switch bowPop, issue 1764). Derek, 2026-12-04: "the
-- "new bow" text hovers with the bow as it moves and doesn't look good just put like a NEW BOW text as a brief popup
-- when putting it on or something".
--
-- Spa/BowGuide.announce used to hang a "New bow!" tag on the bow button, so it rode along while the player dragged
-- the bow. With this switch on, announce arms BowPop instead and shows no tag. The next time a bow goes on the cat
-- (Moments.BowChosen) a pill with the bow picture and NEW BOW pops over the cat's head, stays still, and fades: in the
-- world over the cat, so it never covers the step line or the tip line at the top of the screen.
--
--   pop      grows from POP_FROM past full and settles (as the HUD's pops), holds, then fades over FADE
--   comfort  Reduced Motion: no grow, it simply shows and fades
--
-- Client only and cosmetic: it listens to the moment and decides nothing.
--
--   BowPop.at(t) -> (scale, seen)   pure: the pill's scale and how seen it is (0 to 1) at t seconds
--   BowPop.arm()                    the next bow put on the cat this session pops NEW BOW (BowGuide.announce)
--   BowPop.show(cat)                pops it over `cat` now
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BowPop = {}

BowPop.FLAG = "bowPop"
BowPop.POP_FROM = 0.4
BowPop.GROW = 0.15 -- seconds to grow past full
BowPop.SETTLE = 0.15 -- seconds to settle back to full
BowPop.OVER = 1.12 -- the peak scale
BowPop.HOLD = 1.3 -- seconds it stays at full
BowPop.FADE = 0.35
BowPop.SECONDS = BowPop.GROW + BowPop.SETTLE + BowPop.HOLD + BowPop.FADE
BowPop.TEXT = "NEW BOW"
BowPop.ABOVE = 1.6 -- studs over the top of the cat's box
local NAME = "CleanACat_Fx_BowPop"
local YELLOW = Color3.fromRGB(255, 214, 51)
local INK = Color3.fromHex("45226B") -- the game's outline ink

function BowPop.at(t: number): (number, number)
	if t < 0 or t >= BowPop.SECONDS then
		return 1, 0
	end
	local scale
	if t < BowPop.GROW then
		scale = BowPop.POP_FROM + (BowPop.OVER - BowPop.POP_FROM) * t / BowPop.GROW
	elseif t < BowPop.GROW + BowPop.SETTLE then
		scale = BowPop.OVER - (BowPop.OVER - 1) * (t - BowPop.GROW) / BowPop.SETTLE
	else
		scale = 1
	end
	local fadeFrom = BowPop.SECONDS - BowPop.FADE
	local seen = if t > fadeFrom then 1 - (t - fadeFrom) / BowPop.FADE else 1
	return scale, seen
end

local armed = false
local listening = false

function BowPop.show(cat: Model)
	if not cat:IsDescendantOf(workspace) then
		return
	end
	local Client = script.Parent.Parent
	local Effects = require(script.Parent) :: any
	local Icons =
		require(Client:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons")) :: any
	local still = Effects.reducedMotion()
	local box, size = cat:GetBoundingBox()
	local anchor = Instance.new("Attachment")
	anchor.Name = NAME
	local root = cat.PrimaryPart or cat:FindFirstChildWhichIsA("BasePart", true)
	if root == nil then
		anchor:Destroy()
		return
	end
	local rootPart = root :: BasePart
	anchor.Parent = rootPart
	anchor.WorldPosition = box.Position + Vector3.new(0, size.Y / 2 + BowPop.ABOVE, 0)

	local tag = Instance.new("BillboardGui")
	tag.Name = NAME
	tag.Size = UDim2.fromOffset(190, 56)
	tag.AlwaysOnTop = true
	tag.LightInfluence = 0
	tag.Adornee = anchor
	local pill = Instance.new("Frame")
	pill.Size = UDim2.fromScale(1, 1)
	pill.BackgroundColor3 = YELLOW
	pill.Parent = tag
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = pill
	local stroke = Instance.new("UIStroke")
	stroke.Color = INK
	stroke.Thickness = 3
	stroke.Parent = pill
	local scale = Instance.new("UIScale")
	scale.Scale = if still then 1 else BowPop.POP_FROM
	scale.Parent = pill
	local picture = Instance.new("ImageLabel")
	picture.BackgroundTransparency = 1
	picture.Size = UDim2.fromScale(0.3, 1.1)
	picture.Position = UDim2.fromScale(0.02, -0.05)
	picture.Image = Icons.IMAGES.Bow
	picture.ScaleType = Enum.ScaleType.Fit
	picture.Parent = pill
	local words = Instance.new("TextLabel")
	words.BackgroundTransparency = 1
	words.Size = UDim2.fromScale(0.64, 0.8)
	words.Position = UDim2.fromScale(0.33, 0.1)
	words.Font = Enum.Font.FredokaOne
	words.TextScaled = true
	words.TextColor3 = INK
	words.Text = BowPop.TEXT
	words.Parent = pill
	tag.Parent = anchor
	Effects.burst("revealSparkle", anchor.WorldPosition)

	local began = os.clock()
	local connection: RBXScriptConnection? = nil
	connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - began
		if t >= BowPop.SECONDS or anchor.Parent == nil then
			if connection then
				connection:Disconnect()
				connection = nil
			end
			anchor:Destroy()
			return
		end
		local s, seen = BowPop.at(t)
		if not still then
			scale.Scale = s
		end
		pill.BackgroundTransparency = 1 - seen
		stroke.Transparency = 1 - seen
		picture.ImageTransparency = 1 - seen
		words.TextTransparency = 1 - seen
	end)
end

function BowPop.arm()
	armed = true
	if listening then
		return
	end
	listening = true
	local Moments = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Moments")) :: any
	if Moments.BowChosen == nil then
		return
	end
	Moments.BowChosen:Connect(function(cat: any)
		if not armed then
			return
		end
		armed = false
		if typeof(cat) == "Instance" and cat:IsA("Model") then
			BowPop.show(cat)
		end
	end)
end

return BowPop
