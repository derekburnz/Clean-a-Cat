--!strict
-- PhotoTap (switch photoTap, issue 3330; Shared.PhotoTapRules has the rule and the numbers): the photo camera asks for
-- its tap. While the camera waits an arrow bobs over it, pointing down at it, and the whole stand is outlined in
-- yellow on the first photo of a visit and again after PhotoTapRules.IDLE seconds with no tap. Client only and
-- cosmetic: ScrubController still takes the photo (the same RequestPhoto), this only shows where to tap.
--
--   PhotoTap.show(target, model)   the camera's tap box and its model are up: the arrow, and the outline when due
--   PhotoTap.hide()                the camera went (the photo was taken, the wash ended)
--   PhotoTap.showing() -> boolean  (switch photoOneArrow, issue 4129) is the arrow over the camera on the screen now
--   PhotoTap.waited() -> number    (switch bowEasy, issue 5397) seconds the camera has waited; 0 with none up
--   PhotoTap.away(target, at) -> number?         pixels on the screen from `at` to the camera's middle; nil when
--                                                the camera is not on the screen
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ArrowGateRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ArrowGateRules"))
local BowEasyRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BowEasyRules"))
local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local PhotoTapRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PhotoTapRules"))
local TapArrow = require(script.Parent:WaitForChild("TapArrow"))

local PhotoTap = {}

local YELLOW = TapArrow.FILL
local OUTLINE = "PH_PhotoTapOutline"

type Shown = {
	target: BasePart,
	arrow: BillboardGui,
	light: Highlight?,
	lift: number,
	began: number,
	first: boolean,
	beat: RBXScriptConnection?,
	model: Model?, -- (bowEasy) the camera, which hops, and
	home: CFrame, -- where it stands
	hop: number, -- how high it is, as last set
}

local shown: Shown? = nil
local photos = 0 -- cameras shown this visit: the first one is outlined at once

function PhotoTap.hide()
	local was = shown
	shown = nil
	if was == nil then
		return
	end
	if was.beat then
		was.beat:Disconnect()
	end
	local model = was.model
	if model and was.hop ~= 0 then
		model:PivotTo(was.home)
	end
	was.arrow:Destroy()
	if was.light then
		was.light:Destroy()
	end
end

function PhotoTap.show(target: BasePart, model: Model?)
	local have = shown
	if have and have.target == target and have.arrow.Parent ~= nil then
		return -- already up for this camera: its idle clock keeps running
	end
	PhotoTap.hide()
	photos += 1
	local Hints = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Hints")) :: any
	local still = Comfort.reducedMotion()
	local lift = target.Size.Y / 2 + 0.2
	local arrow = TapArrow.make(
		PhotoTapRules.ARROW_PX,
		target,
		lift,
		ArrowGateRules.during(function(): boolean
			return target.Parent ~= nil and target.CanQuery -- the camera is there and still takes the tap
		end)
	)
	arrow.Enabled = not LiveFlags.isOn("calmTips") -- never for a frame
	arrow.Parent = target
	Hints.mark(arrow) -- (hintsToggle) off with Hints off
	local light: Highlight? = nil
	if model then
		local made = Instance.new("Highlight")
		made.Name = OUTLINE
		made.FillColor = YELLOW
		made.OutlineColor = YELLOW
		made.FillTransparency = 0.7
		made.OutlineTransparency = 0
		made.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		made.Enabled = false
		made.Adornee = model
		made.Parent = model
		Hints.mark(made)
		light = made
	end
	local now: Shown = {
		target = target,
		arrow = arrow,
		light = light,
		lift = lift,
		began = os.clock(),
		first = photos == 1,
		beat = nil,
		model = model,
		home = if model then model:GetPivot() else CFrame.identity,
		hop = 0,
	}
	shown = now
	now.beat = RunService.RenderStepped:Connect(function()
		if shown ~= now then
			return
		end
		if target.Parent == nil or not target.CanQuery then
			PhotoTap.hide() -- the camera went without a word
			return
		end
		local waited = os.clock() - now.began
		local wave = PhotoTapRules.wave(waited, still)
		local hop = if LiveFlags.isOn(BowEasyRules.FLAG)
			then BowEasyRules.hop(waited, still) * BowEasyRules.CAMERA_HOP
			else 0
		if model and hop ~= now.hop then
			now.hop = hop
			model:PivotTo(now.home + Vector3.new(0, hop, 0)) -- (bowEasy, issue 5397) its tap box stays put
		end
		TapArrow.bob(arrow, lift, PhotoTapRules.ARROW_BOB * wave)
		local mayShow = not LiveFlags.isOn("calmTips") and TapArrow.mayShow(arrow) -- (tapArrow, issue 3918) none while the player is out of the wash view
		arrow.Enabled = mayShow
		local made = now.light
		if made then
			made.Enabled = mayShow and PhotoTapRules.outlined(now.first, waited)
			made.FillTransparency = 0.55 + 0.3 * wave
		end
	end)
end

-- (photoOneArrow) The show-how finger (UI/HUD/ShowHow) asks: while this arrow shows, it stays off the camera.
function PhotoTap.showing(): boolean
	local have = shown
	return have ~= nil and have.arrow.Parent ~= nil and have.arrow.Enabled
end

function PhotoTap.waited(): number
	local have = shown
	return if have then os.clock() - have.began else 0
end

function PhotoTap.away(target: BasePart, at: Vector2): number?
	local camera = Workspace.CurrentCamera
	if camera == nil or target.Parent == nil then
		return nil
	end
	local point, visible = camera:WorldToScreenPoint(target.Position)
	if not visible then
		return nil
	end
	return (Vector2.new(point.X, point.Y) - at).Magnitude
end

return PhotoTap
