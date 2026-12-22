--!strict
-- GainPop: a small pill over a thing in the world that says what the player just gained there, as a picture and a
-- short word (issue 3979, switch sceneReal: a coin and "+2 a cat" over the player's tub when a tub build finishes).
-- It pops in, holds and fades with BowPop's timing (BowPop.at) and takes itself away. Client only and cosmetic.
-- Reduced Motion: no pop, it just shows and fades.
--
--   GainPop.size(text) -> (number, number)        pure: the pill's width and height in pixels for `text`
--   GainPop.show(at, icon, text, parent)          the pill over world point `at`; icon is an Icons.IMAGES key (an
--                                                 icon with no picture shows nothing: words never stand alone)
local RunService = game:GetService("RunService")

local BowPop = require(script.Parent:WaitForChild("BowPop"))

local GainPop = {}

GainPop.HEIGHT = 56 -- pixels
GainPop.PER_LETTER = 17 -- pixels of width a letter takes at that height
GainPop.MIN_WIDTH = 120
GainPop.MAX_WIDTH = 260
local NAME = "CleanACat_Fx_GainPop"
local YELLOW = Color3.fromRGB(255, 214, 51)
local INK = Color3.fromHex("45226B") -- the game's outline ink

-- The pill is as wide as its picture and words need, within MIN_WIDTH and MAX_WIDTH.
function GainPop.size(text: string): (number, number)
	local width = GainPop.HEIGHT + 16 + #text * GainPop.PER_LETTER
	return math.clamp(width, GainPop.MIN_WIDTH, GainPop.MAX_WIDTH), GainPop.HEIGHT
end

function GainPop.show(at: Vector3, icon: string, text: string, parent: Instance)
	local Client = script.Parent.Parent
	local Effects = require(script.Parent) :: any
	local Icons =
		require(Client:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons")) :: any
	local image = Icons.IMAGES[icon]
	if type(image) ~= "string" or image == "" then
		return -- words are never shown alone: no picture, no pill
	end
	local still = Effects.reducedMotion()
	local anchor = Instance.new("Part")
	anchor.Name = NAME
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = at

	local width, height = GainPop.size(text)
	local tag = Instance.new("BillboardGui")
	tag.Name = NAME
	tag.Size = UDim2.fromOffset(width, height)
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
	local share = height / width -- the picture is a square as tall as the pill
	local picture = Instance.new("ImageLabel")
	picture.BackgroundTransparency = 1
	picture.Size = UDim2.fromScale(share * 0.9, 0.9)
	picture.Position = UDim2.fromScale(share * 0.12, 0.05)
	picture.Image = image
	picture.ScaleType = Enum.ScaleType.Fit
	picture.Parent = pill
	local words = Instance.new("TextLabel")
	words.BackgroundTransparency = 1
	words.Size = UDim2.fromScale(1 - share * 1.25, 0.72)
	words.Position = UDim2.fromScale(share * 1.08, 0.14)
	words.Font = Enum.Font.FredokaOne
	words.TextScaled = true
	words.TextColor3 = INK
	words.Text = text
	words.Parent = pill
	tag.Parent = anchor
	anchor.Parent = parent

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

return GainPop
