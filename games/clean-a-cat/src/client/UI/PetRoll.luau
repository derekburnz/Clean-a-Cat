--!strict
-- PetRoll: the side scrolling roll as a crate opens (switch petRoll, issue 1246). A strip of pet cards slides under a
-- gold marker, slows and stops on the pet the server already picked (RollRules.strip: the cards next to the stop are
-- never rarer than that pet, so there is no near miss). The roll is the same length for every pet. A tap skips it,
-- except on the player's first opening. Reduced Motion: no slide, the strip shows stopped on the pet at once.
--
--   PetRoll.play(strip, canSkip, done, heading?)   shows the strip over the screen (its own ScreenGui), then calls
--                                        done() once it is gone; `heading` (crateShelf, issue 2622) names the crate
--                                        opening, "Opening Garden Crate", in place of "Opening your crate..."
--   PetRoll.isPlaying() -> boolean
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local Moments = require(Shared:WaitForChild("Moments"))
local RollRules = require(Shared:WaitForChild("RollRules"))
local SceneSkips = require(Shared:WaitForChild("SceneSkips"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local DeviceWords = require(script.Parent:WaitForChild("DeviceWords"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))

local PetRoll = {}

local CARD = Vector2.new(124, 150) -- design px
local GAP = 12
local BAND_H = 190
local HOLD = 0.9 -- seconds the won card stays big before the reveal
local DIM = 0.4

local playing = false

function PetRoll.isPlaying(): boolean
	return playing
end

local function card(kind: string, parent: Instance, index: number): Frame
	local rarity = CrateRules.rarityOf(kind) or "Common"
	local box = Instance.new("Frame")
	box.Name = `Card{index}`
	box.Size = UDim2.fromOffset(CARD.X, CARD.Y)
	box.Position = UDim2.fromOffset((index - 1) * (CARD.X + GAP), 0)
	box.BackgroundColor3 = Kit.WHITE
	Kit.corner(box, UDim.new(0, 16))
	local edge = Kit.stroke(box, 4)
	edge.Color = Kit.RARITY[rarity] or Kit.INK
	local pic = Instance.new("Frame")
	pic.Name = "Pic"
	pic.BackgroundTransparency = 1
	pic.AnchorPoint = Vector2.new(0.5, 0)
	pic.Position = UDim2.new(0.5, 0, 0, 10)
	pic.Size = UDim2.fromOffset(CARD.X - 30, CARD.X - 30)
	pic.Parent = box
	Portraits.draw(kind, rarity, pic, true)
	local name = Instance.new("TextLabel")
	name.Name = "Name"
	name.BackgroundTransparency = 1
	name.Font = Kit.FONT
	name.TextColor3 = Kit.INK
	name.TextSize = 20
	name.AnchorPoint = Vector2.new(0.5, 1)
	name.Position = UDim2.new(0.5, 0, 1, -8)
	name.Size = UDim2.new(1, -10, 0, 24)
	name.Text = kind
	Kit.shrinkToFit(name, 20)
	name.Parent = box
	box.Parent = parent
	return box
end

function PetRoll.play(strip: { string }, canSkip: boolean, done: () -> (), heading: string?)
	playing = true
	local screen = Instance.new("ScreenGui")
	screen.Name = "CleanACat_PetRoll"
	screen.DisplayOrder = 50
	screen.IgnoreGuiInset = true
	-- (issue 2275) the whole screen, under the notch too: a cover kept to the safe area leaves a bar at
	-- each side of a notch phone held sideways
	screen.ScreenInsets = Enum.ScreenInsets.None
	-- each frame draws over its parent: a new ScreenGui is Global, so the cards (ZIndex 1) hid under the band (51)
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.ResetOnSpawn = false
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local root: Instance = screen
	local gui = Instance.new("Frame")
	gui.Name = "PetRoll"
	gui.Size = UDim2.fromScale(1, 1)
	gui.BackgroundColor3 = Color3.new(0, 0, 0)
	gui.BackgroundTransparency = DIM
	gui.ZIndex = 50
	gui.Parent = root

	local scale, _ = Kit.screenScale()
	local band = Instance.new("Frame")
	band.Name = "Band"
	band.AnchorPoint = Vector2.new(0.5, 0.5)
	band.Position = UDim2.fromScale(0.5, 0.5)
	band.Size = UDim2.new(1, 0, 0, BAND_H * scale)
	band.BackgroundColor3 = Kit.CREAM
	band.ClipsDescendants = true
	band.ZIndex = 51
	band.Parent = gui
	local bandScale = Instance.new("UIScale")
	bandScale.Scale = 1
	bandScale.Parent = band

	local row = Instance.new("Frame")
	row.Name = "Row"
	row.BackgroundTransparency = 1
	row.AnchorPoint = Vector2.new(0, 0.5)
	row.Size = UDim2.fromOffset(#strip * (CARD.X + GAP), CARD.Y)
	row.Parent = band
	local rowScale = Instance.new("UIScale")
	rowScale.Scale = scale
	rowScale.Parent = row
	local cards: { Frame } = {}
	for index, kind in strip do
		cards[index] = card(kind, row, index)
	end

	-- the gold marker over the middle: a frame round the middle card, and a notch above and below
	local marker = Instance.new("Frame")
	marker.Name = "Marker"
	marker.AnchorPoint = Vector2.new(0.5, 0.5)
	marker.Position = UDim2.fromScale(0.5, 0.5)
	marker.Size = UDim2.fromOffset((CARD.X + 10) * scale, (CARD.Y + 10) * scale)
	marker.BackgroundTransparency = 1
	marker.ZIndex = 53
	Kit.corner(marker, UDim.new(0, 18))
	local ring = Kit.stroke(marker, 5)
	ring.Color = Kit.GOLD
	marker.Parent = band

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Font = Kit.FONT
	title.TextColor3 = Kit.WHITE
	title.TextStrokeTransparency = 0.3
	title.TextSize = 34 * scale
	title.AnchorPoint = Vector2.new(0.5, 1)
	title.Position = UDim2.new(0.5, 0, 0.5, -(BAND_H / 2 + 12) * scale)
	title.Size = UDim2.new(1, 0, 0, 40 * scale)
	title.Text = heading or "Opening your crate..."
	title.ZIndex = 52
	title.Parent = gui

	local skip: TextButton? = nil
	local skipHint: TextLabel? = nil
	if canSkip then
		local button = Instance.new("TextButton")
		button.Name = "Skip"
		button.BackgroundTransparency = 1
		button.Size = UDim2.fromScale(1, 1)
		button.Text = ""
		button.ZIndex = 54
		button.Parent = gui
		local hint = Instance.new("TextLabel")
		hint.Name = "Hint"
		hint.BackgroundTransparency = 1
		hint.Font = Kit.FONT
		hint.TextColor3 = Kit.WHITE
		hint.TextStrokeTransparency = 0.4
		hint.TextSize = 22 * scale
		hint.AnchorPoint = Vector2.new(0.5, 0)
		hint.Position = UDim2.new(0.5, 0, 0.5, (BAND_H / 2 + 12) * scale)
		hint.Size = UDim2.new(1, 0, 0, 28 * scale)
		hint.Text = "Tap to skip"
		DeviceWords.follow(hint) -- (deviceWords) Press to skip on a controller, Click with a mouse
		hint.ZIndex = 52
		hint.Parent = gui
		skip = button
		skipHint = hint
	end

	-- where the row sits so card `at` (a float) is in the middle of the band
	local step = (CARD.X + GAP) * scale
	local function place(at: number)
		local width = band.AbsoluteSize.X
		row.Position = UDim2.new(0, width / 2 - (at - 1) * step - CARD.X * scale / 2, 0.5, 0)
	end
	local from = 3
	local to = RollRules.LAND
	local started = os.clock()
	local skipped = Comfort.reducedMotion()
	if skip then
		skip.Activated:Connect(function()
			if not skipped then
				SceneSkips.skipped:Fire("crate_roll", os.clock() - started, 0) -- (sceneSkip, issue 1398)
			end
			skipped = true
		end)
	end
	local finished = false
	local function finish()
		if finished then
			return
		end
		finished = true
		-- (issue 1812) the roll has landed: nothing is left to skip, and the card's own "Tap to close" sits in the
		-- same place, so the two never show at once
		if skipHint then
			skipHint.Visible = false
		end
		place(to)
		title.Text = `You got {strip[to]}!`
		local won = cards[to]
		won.ZIndex = 55
		-- (issue 2275) grow from the card's middle: a UIScale grows a box from its anchor, so from the top left corner
		-- the card slid down and right out of the gold frame and the band cut off its outline's bottom
		won.AnchorPoint = Vector2.new(0.5, 0.5)
		won.Position = UDim2.fromOffset((to - 1) * (CARD.X + GAP) + CARD.X / 2, CARD.Y / 2)
		Moments.PetRollLanded:Fire(won, strip[to])
		local grow = Instance.new("UIScale")
		grow.Parent = won
		local popAt = os.clock()
		local pop: RBXScriptConnection
		pop = RunService.RenderStepped:Connect(function()
			local t = os.clock() - popAt
			grow.Scale = if t < 0.15
				then 1 + 0.2 * t / 0.15
				elseif t < 0.3 then 1.2 - 0.08 * (t - 0.15) / 0.15
				else 1.12
			if t >= 0.3 then
				pop:Disconnect()
			end
		end)
		task.delay(HOLD, function()
			screen:Destroy()
			playing = false
			done()
		end)
	end
	place(from)
	local move: RBXScriptConnection
	move = RunService.RenderStepped:Connect(function()
		if skipped then
			move:Disconnect()
			finish()
			return
		end
		local share = RollRules.at(os.clock() - started)
		place(from + (to - from) * share)
		if share >= 1 then
			move:Disconnect()
			finish()
		end
	end)
end

return PetRoll
