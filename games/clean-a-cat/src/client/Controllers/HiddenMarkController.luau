--!strict
-- HiddenMarkController (switch hiddenMarks, issue 3094): once the cat's mud is scrubbed off, the server says whether
-- this wash hid the cat's mark (the player attribute HiddenMarkRules.ATTRIBUTE, set only after the scrub, cleared for
-- the next cat). This draws the mark where the mud was, with a small pop and "Hidden mark!". It only shows: the
-- server rolled the mark and stamps it in the Cat Index when the wash is paid, and nothing here fires a remote.
-- The mark is a placeholder icon on a billboard until the model area's mark decals are in.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HiddenMarkRules = require(Shared:WaitForChild("HiddenMarkRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local HiddenMarkController = {}

local GUI_NAME = "CleanACat_HiddenMark"
local SIZE = 1.6 -- studs across the mark
local POP = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local scrub: any = nil
local shown: BillboardGui? = nil

-- The part of `model` nearest `spot`, so the mark rides on the cat.
local function nearestPart(model: Model, spot: Vector3): BasePart?
	local best: BasePart? = nil
	local bestDistance = math.huge
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local part = item :: BasePart
			local distance = (part.Position - spot).Magnitude
			if part.Transparency < 1 and distance < bestDistance then
				best, bestDistance = part, distance
			end
		end
	end
	return best
end

local function clear()
	local old = shown
	shown = nil
	if old then
		old:Destroy()
	end
end

local function draw(mark: string)
	clear()
	if scrub == nil then
		return
	end
	local model, spot = scrub.markSpot()
	if model == nil or spot == nil then
		return
	end
	local part = nearestPart(model, spot)
	if part == nil then
		return
	end
	local Icons =
		require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))
	local gui = Instance.new("BillboardGui")
	gui.Name = GUI_NAME
	gui.Adornee = part
	gui.Size = UDim2.fromScale(SIZE, SIZE * 1.4)
	gui.StudsOffsetWorldSpace = spot - part.Position
	gui.LightInfluence = 0
	gui.MaxDistance = 60
	gui.ResetOnSpawn = false
	local scale = Instance.new("UIScale")
	scale.Scale = 0.2
	scale.Parent = gui
	local iconBox = Instance.new("Frame")
	iconBox.Name = "Mark"
	iconBox.BackgroundTransparency = 1
	iconBox.Size = UDim2.fromScale(1, 1 / 1.4)
	iconBox.Parent = gui
	Icons.draw(mark, iconBox)
	local say = Instance.new("TextLabel")
	say.Name = "Say"
	say.BackgroundTransparency = 1
	say.AnchorPoint = Vector2.new(0.5, 1)
	say.Position = UDim2.fromScale(0.5, 1)
	say.Size = UDim2.fromScale(2.4, 0.4 / 1.4)
	say.Font = Enum.Font.FredokaOne
	say.TextScaled = true
	say.TextColor3 = Color3.new(1, 1, 1)
	local ink = Instance.new("UIStroke") -- the outline on the words, so no letter holes
	ink.Color = Color3.fromHex("45226B")
	ink.Thickness = 2
	ink.Parent = say
	say.Text = "Hidden mark!"
	say.Parent = gui
	gui.Parent = model -- goes with the cat when it leaves the tub
	shown = gui
	TweenService:Create(scale, POP, { Scale = 1 }):Play()
	-- the words fade after a moment; the mark stays on the cat for the rest of the wash
	task.delay(2.5, function()
		if say.Parent then
			TweenService:Create(say, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
			TweenService:Create(ink, TweenInfo.new(0.5), { Transparency = 1 }):Play()
		end
	end)
end

local function update()
	local value = Players.LocalPlayer:GetAttribute(HiddenMarkRules.ATTRIBUTE)
	if
		type(value) == "string"
		and table.find(HiddenMarkRules.MARKS, value) ~= nil
		and LiveFlags.isOn(HiddenMarkRules.FLAG)
	then
		draw(value)
	else
		clear()
	end
end

function HiddenMarkController.Init(controllers: { [string]: any })
	scrub = controllers.ScrubController
end

function HiddenMarkController.Start()
	Players.LocalPlayer:GetAttributeChangedSignal(HiddenMarkRules.ATTRIBUTE):Connect(update)
	update()
end

return HiddenMarkController
