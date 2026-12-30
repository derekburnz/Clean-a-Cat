--!strict
-- PressHint: the "hold to clean" hand (switch pressHand, issue 2597, PressHintRules). Derek, 2026-12-09: "if the player
-- is on top of the cat with the proper tool but not clicking show them a click down hand". While the pointer rests on
-- the cat with the wash step's tool and nothing is pressed, a small pointing hand presses down on that spot and a ring
-- opens under its fingertip while it holds, then lifts and presses again. It shows after PressHintRules.WAIT, so a
-- pointer passing over the cat shows nothing, and it goes at once on any press.
--
--   PressHint.build(playerGui, windowOpen)  makes it once, hidden, in its own ScreenGui in GUI space (as
--                                            InputObject.Position); windowOpen() hides it under any open window
--   PressHint.rest(at)                       where the pointer rests on the cat (ScrubController.restingOnCat), nil
--                                            when it pressed, left the cat or the step has no tool
--   PressHint.showing()                      whether the hand is on the screen now: the show-how finger waits then
--   PressHint.moved()                        (washUiFixes) the step's bar moved: the hand waits for it to stand still
--   PressHint.newStep()                      (washUiFixes) a new step: the bar has not moved yet
--   PressHint.stroked()                      (recapCalm) a finger or the button is down on the wash: the hand waits
--                                            until the strokes stop, whatever the bar does
--   PressHint.step(name)                     (tapRub, issue 5169) the wash meter's step: in the scrub, the foam and the
--                                            brush the pressed hand rubs, as a press held still does nothing there
--
-- On a mouse `at` follows the hover; on a phone it is where the finger lifted off the cat, and stays until the next
-- touch. It only shows: it is not pressable and never takes a touch.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PressHintRules = require(Shared:WaitForChild("PressHintRules"))
local RecapCalmRules = require(Shared:WaitForChild("RecapCalmRules"))
local TapRubRules = require(Shared:WaitForChild("TapRubRules"))
local WashUiFixesRules = require(Shared:WaitForChild("WashUiFixesRules"))

local Comfort = require(script.Parent.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))

local PressHint = {}

PressHint.FLAG = PressHintRules.FLAG

local HAND = 56 -- design px: the hand's box, a little smaller than the show-how hand so the tool stays in view
local RING = 30 -- design px: the ring under the fingertip at rest; it grows by half while held
local STRONGEST = 0.15 -- the hand's see-through at its strongest: clear, but the tool under it still shows

type Parts = { layer: ScreenGui, holder: Frame, hand: Frame, ring: Frame }

local parts: Parts? = nil
local windowOpen: (() -> boolean)? = nil
local restAt: Vector2? = nil
local restSince: number? = nil
local movedAt: number? = nil -- (washUiFixes, issue 3166) when the step's bar last moved; nil before it moves
local strokedAt: number? = nil -- (recapCalm, issue 3182) when the player last stroked the cat; nil before a stroke
local meterStep: string? = nil -- (tapRub) the wash meter's step
local shownFor = 0
local shown = false

local function hide(p: Parts)
	p.holder.Visible = false
	shownFor = 0
	shown = false
end

local function paint(frame: Instance, see: number)
	for _, piece in frame:GetDescendants() do
		if piece:IsA("ImageLabel") then
			(piece :: ImageLabel).ImageTransparency = see
		elseif piece:IsA("TextLabel") then -- the stand-in hand is a glyph
			(piece :: TextLabel).TextTransparency = see
		end
	end
end

local function step(dt: number)
	local p = parts
	if p == nil then
		return
	end
	local covered = if windowOpen then windowOpen() else false
	local at = restAt
	local now = os.clock()
	if
		at == nil
		or not LiveFlags.isOn(PressHint.FLAG)
		or LiveFlags.isOn("calmTips") -- the show-how finger is the one tip
		or not RecapCalmRules.handDue(
			WashUiFixesRules.handDue(
				PressHintRules.due(restSince, now, false, covered),
				movedAt,
				now,
				LiveFlags.isOn(WashUiFixesRules.FLAG)
			),
			strokedAt,
			now,
			LiveFlags.isOn(RecapCalmRules.FLAG)
		)
	then
		hide(p)
		return
	end
	shownFor += dt
	shown = true
	local scale = Kit.screenScale()
	local pressed = if Comfort.reducedMotion()
		then 0.5 + 0.5 * math.sin(shownFor * math.pi) -- Reduced Motion: a slow press in place
		else PressHintRules.pressed(shownFor)
	local see = PressHintRules.seeThrough(shownFor, STRONGEST)
	local rubX, rubY = 0, 0
	if TapRubRules.rubs(meterStep) and LiveFlags.isOn(TapRubRules.FLAG) then
		-- (tapRub, issue 5169) down on the fur and rubbing; with Reduced Motion it stays the slow press in place
		if not Comfort.reducedMotion() then
			rubX, rubY = TapRubRules.hand(meterStep, shownFor)
			pressed = 1
		end
	end
	local side = HAND * scale * (1 - 0.1 * pressed)
	local dip = HAND * scale * PressHintRules.DIP * (1 - pressed)
	p.holder.Position = UDim2.fromOffset(at.X + rubX * side, at.Y + rubY * side)
	-- the fingertip (the turned hand's top middle) sits on the spot when pressed, and lifts a little below it between
	-- presses, so it reads as a push down onto the cat
	p.hand.Size = UDim2.fromOffset(side, side)
	p.hand.Position = UDim2.fromOffset(0, side / 2 + dip)
	paint(p.hand, see)
	local ring = RING * scale * (1 + 0.5 * pressed)
	p.ring.Size = UDim2.fromOffset(ring, ring)
	p.ring.BackgroundTransparency = 1 - 0.5 * pressed * (1 - see)
	local stroke = p.ring:FindFirstChildOfClass("UIStroke") :: UIStroke?
	if stroke then
		stroke.Transparency = 1 - pressed * (1 - see)
	end
	p.holder.Visible = true
end

function PressHint.rest(at: Vector2?)
	if at == nil then
		restAt = nil
		restSince = nil
		return
	end
	if restAt == nil then
		restSince = os.clock()
	end
	restAt = at
end

-- (washUiFixes, issue 3166) The step's bar moved: on a phone the hand showed 0.6 s after every lift, so it flashed
-- between Brush strokes. It now waits WashUiFixesRules.MOVING after the last move.
function PressHint.moved()
	movedAt = os.clock()
end

function PressHint.newStep()
	movedAt = nil
	strokedAt = nil
end

-- (recapCalm, issue 3182) A finger or the mouse button is down on the wash. Through a Brush stall the bar stands
-- still, so the hand flashed between strokes; it now waits RecapCalmRules.STROKING after the last stroke.
function PressHint.stroked()
	strokedAt = os.clock()
end

-- (tapRub) The wash meter's step (WashMeter.STEPS), nil with no bar.
function PressHint.step(name: string?)
	meterStep = name
end

function PressHint.showing(): boolean
	return shown
end

function PressHint.build(playerGui: Instance, anyWindowOpen: (() -> boolean)?)
	if parts then
		return
	end
	windowOpen = anyWindowOpen
	local layer = Instance.new("ScreenGui")
	layer.Name = "PressHint"
	require(script.Parent.Parent:WaitForChild("Hints")).mark(layer) -- (hintsToggle) off with Hints off
	layer.ResetOnSpawn = false
	layer.IgnoreGuiInset = false -- GUI space, as InputObject.Position
	layer.DisplayOrder = 20 -- with the show-how finger: over the HUD, under windows (it hides while one is open)
	layer.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local holder = Instance.new("Frame")
	holder.Name = "Press"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(0, 0)
	holder.Visible = false
	holder.Active = false
	holder.Parent = layer
	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.BackgroundColor3 = Kit.WHITE
	ring.BackgroundTransparency = 1
	ring.Active = false
	Kit.corner(ring, UDim.new(0.5, 0))
	local stroke = Instance.new("UIStroke")
	stroke.Color = Kit.INK
	stroke.Thickness = 3
	stroke.Transparency = 1
	stroke.Parent = ring
	ring.Parent = holder
	local hand = Instance.new("Frame")
	hand.Name = "Hand"
	hand.BackgroundTransparency = 1
	hand.AnchorPoint = Vector2.new(0.5, 0.5)
	hand.Rotation = 90 -- the left-pointing hand turned to point up, as the show-how hand
	hand.ZIndex = 2
	hand.Active = false
	hand.Parent = holder
	Icons.draw("Pointer", hand)
	layer.Parent = playerGui
	parts = { layer = layer, holder = holder, hand = hand, ring = ring }
	RunService.Heartbeat:Connect(step)
	-- a new character or a lost window focus never leaves the hand up
	Players.LocalPlayer.CharacterAdded:Connect(function()
		PressHint.rest(nil)
	end)
end

return PressHint
