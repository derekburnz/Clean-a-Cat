--!strict
-- Rainbow (switch starterStack, issue 4747; Derek 2026-12-27: "a rainbow on the robux to sell it well (do that also for
-- 2x money text) and the coloring changes so its easy to see"): words whose colours slide slowly through the rainbow.
-- One UIGradient a word, and one clock for all of them that writes the next of a few ready-made colour rows ten times a
-- second (StarterStackRules.sweep). The clock runs only while one of the words is on screen: hidden words (a wash, an
-- open window, the offer gone) are looked at twice a second and cost nothing else, and with none it ends. With Reduced
-- Motion the rainbow stands still.
--   Rainbow.paint(words, on)   gives `words` the rainbow, or their own colour back
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local StarterStackRules = require(Shared:WaitForChild("StarterStackRules"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))

local Rainbow = {}

local NAME = "Rainbow"
local LOOK = 0.5 -- seconds between two looks while none of the words shows
-- White for the gradient to tint, and one step off it: TextInk's copy of the letters takes on a new gradient when the
-- words' colour changes, and plain white words would not change it.
local BASE = Color3.fromRGB(255, 254, 255)

type Painted = { gradient: UIGradient, own: Color3, gone: RBXScriptConnection }

local painted: { [TextLabel]: Painted } = {}
local rows: { ColorSequence } = {} -- made once, at the first word
local step = 0
local running = false

local function row(at: number): ColorSequence
	if #rows == 0 then
		for index = 1, StarterStackRules.STEPS do
			local points: { ColorSequenceKeypoint } = {}
			local colours = StarterStackRules.sweep(index - 1)
			for place, colour in colours do
				table.insert(
					points,
					ColorSequenceKeypoint.new((place - 1) / (#colours - 1), colour)
				)
			end
			rows[index] = ColorSequence.new(points)
		end
	end
	return rows[at % #rows + 1]
end

local function onScreen(words: TextLabel): boolean
	local at: Instance? = words
	while at and at:IsA("GuiObject") do
		if not (at :: GuiObject).Visible then
			return false
		end
		at = at.Parent
	end
	return at ~= nil and (not at:IsA("LayerCollector") or (at :: LayerCollector).Enabled)
end

local function run()
	if running then
		return
	end
	running = true
	task.spawn(function()
		while next(painted) ~= nil do
			local moved = false
			if not Comfort.reducedMotion() then
				for words, each in painted do
					if onScreen(words) then
						if not moved then
							moved = true
							step = (step + 1) % StarterStackRules.STEPS
						end
						each.gradient.Color = row(step)
					end
				end
			end
			task.wait(if moved then StarterStackRules.EVERY else LOOK)
		end
		running = false
	end)
end

local function forget(words: TextLabel): Painted?
	local each = painted[words]
	if each then
		painted[words] = nil
		each.gone:Disconnect()
	end
	return each
end

function Rainbow.paint(words: TextLabel, on: boolean)
	if (painted[words] ~= nil) == on then
		return
	end
	if not on then
		local each = forget(words)
		if each then
			each.gradient:Destroy()
			words.TextColor3 = each.own
		end
		return
	end
	local gradient = Instance.new("UIGradient")
	gradient.Name = NAME
	gradient.Color = row(step)
	gradient.Parent = words
	painted[words] = {
		gradient = gradient,
		own = words.TextColor3,
		gone = words.Destroying:Connect(function()
			forget(words)
		end),
	}
	words.TextColor3 = BASE
	run()
end

return Rainbow
