--!strict
-- WindowDim: the dark sheet behind a window (UI/Window), switch giftsNoFlash (issue 4741, Derek 2026-12-27: "if clicking
-- gift menu from top right it flashes the screen a little bit when opening"). Seen in Studio, frame by frame: the sheet
-- grows with the window's opening pop, from 85 %, so on a phone it stopped short of the screen's left, top and right
-- edges for the first frames, and they flashed bright; on a computer the whole screen went dark in one frame.
--
--   WindowDim.follow(layer, dim, tap)  the sheet covers the screen from the window's first frame and fades in, each time
--                                      `layer` shows; `tap` is the button in it that keeps to the screen
--   WindowDim.gone()                   a dark sheet that is not a window's (the recap card's) has just been hidden
--
-- A window that takes another one's place (a tab, a way back) has its sheet dark at once: a fade there would let the
-- bright game through. One that opens while the lit Helpers button dims the screen (UI/HireSpot) fades on from that dark:
-- that dim goes in the same frame, and a fade from nothing went bright first. No fade with Reduced Motion. With the
-- switch off the sheet is as it always was.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local HireSpot = require(script.Parent:WaitForChild("HireSpot"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local WindowDim = {}

WindowDim.FLAG = "giftsNoFlash"
WindowDim.FADE_SECONDS = 0.12

local REACH_OFF, REACH = 1.5, 3 -- times the layer: at 3 it covers a phone from edge to edge also at the pop's 85 %
local SWAP_SECONDS = 0.05 -- a sheet hidden this short a time ago is being replaced, not opened anew

local goneAt = -math.huge

function WindowDim.gone()
	goneAt = os.clock()
end

function WindowDim.follow(layer: GuiObject, dim: Frame, tap: GuiObject)
	local rest = dim.BackgroundTransparency
	local fading: Tween? = nil
	layer:GetPropertyChangedSignal("Visible"):Connect(function()
		local running = fading
		if running then
			running:Cancel()
			fading = nil
		end
		if dim.BackgroundTransparency ~= rest then
			dim.BackgroundTransparency = rest
		end
		if not layer.Visible then
			WindowDim.gone()
			return
		end
		local on = LiveFlags.isOn(WindowDim.FLAG)
		local reach = if on then REACH else REACH_OFF
		if dim.Size.X.Scale ~= reach then
			dim.Size = UDim2.fromScale(reach, reach)
			tap.Size = UDim2.fromScale(1 / reach, 1 / reach)
		end
		if not on or Comfort.reducedMotion() or os.clock() - goneAt < SWAP_SECONDS then
			return
		end
		dim.BackgroundTransparency = math.max(HireSpot.dark(), rest)
		local tween = TweenService:Create(
			dim,
			TweenInfo.new(WindowDim.FADE_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ BackgroundTransparency = rest }
		)
		fading = tween
		tween:Play()
	end)
end

return WindowDim
