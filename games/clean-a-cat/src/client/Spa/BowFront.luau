--!strict
-- BowFront: holds the bow step's bow in plain sight (switch bowFront, issue 1521, BowFrontRules). Derek on dev,
-- 2026-12-03: "bow is hard to find on placing bow step make it not in the corner".
--
-- ScrubController hands each shown bow button over (BowFront.hold). Every frame the button is put where the
-- screen's lower middle is, in front of the tub, facing the camera, at the scale that keeps it the same size on
-- every screen; it bobs, and a yellow ring pulses behind it. A bow in the player's hand (BowDrag) is left alone, and
-- comes back here when it is let go off the cat. A button that is hidden again (the bow was put on, the visit ended)
-- is let go by itself, so nothing has to tell this module the step is over. Client only, cosmetic.
--
--   BowFront.on() -> boolean
--   BowFront.hold(button, index, count, cat, place)   `place(button, cframe)` is ScrubController's placeBow
--   BowFront.release()                                lets every bow go (a switch flip)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BowFrontRules = require(Shared:WaitForChild("BowFrontRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local BowDrag = require(script.Parent:WaitForChild("BowDrag"))
local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))

local BowFront = {}

BowFront.FLAG = BowFrontRules.FLAG
local RING_NAME = "PH_BowRing"
local YELLOW = Color3.fromRGB(255, 214, 51)
local RING_PULSE = 1.1 -- seconds

type Held = {
	button: BasePart,
	index: number,
	count: number,
	cat: Model,
	place: (BasePart, CFrame) -> (),
	ring: BillboardGui,
	scale: number?, -- the look model's scale as last set
	look: Model?, -- the bow model that was scaled, and
	was: number?, -- its scale before, put back when the bow is let go (the switch off, or the next show without it)
}

local held: { Held } = {}
local frame: RBXScriptConnection? = nil
local began = os.clock()

function BowFront.on(): boolean
	return LiveFlags.isOn(BowFront.FLAG)
end

local function makeRing(button: BasePart): BillboardGui
	local old = button:FindFirstChild(RING_NAME)
	if old then
		old:Destroy()
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = RING_NAME
	gui.Adornee = button
	gui.LightInfluence = 0
	gui.StudsOffset = Vector3.new(0, 0, -0.5) -- behind the bow, as the camera sees it
	gui.Active = false
	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromScale(0.9, 0.9)
	ring.BackgroundColor3 = YELLOW
	ring.BackgroundTransparency = 0.8
	ring.Active = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = ring
	local stroke = Instance.new("UIStroke")
	stroke.Color = YELLOW
	stroke.Thickness = 4
	stroke.Parent = ring
	ring.Parent = gui
	gui.Parent = button
	return gui
end

local function drop(item: Held)
	if item.ring.Parent then
		item.ring:Destroy()
	end
	local look = item.look
	if look and look.Parent and item.was then
		look:ScaleTo(item.was :: number)
	end
end

local function step()
	local camera = Workspace.CurrentCamera
	local now = os.clock() - began
	local still = Comfort.reducedMotion()
	for at = #held, 1, -1 do
		local item = held[at]
		local button = item.button
		-- hidden again (ScrubController's show sets CanQuery), or gone: the step is over for this bow
		if
			button.Parent == nil
			or not button.CanQuery
			or item.cat.Parent == nil
			or not BowFront.on()
		then
			drop(item)
			table.remove(held, at)
		end
	end
	if #held == 0 then
		if frame then
			frame:Disconnect()
			frame = nil
		end
		return
	end
	if camera == nil then
		return
	end
	local eye = camera.CFrame
	for _, item in held do
		local pulse = 0.5 + 0.5 * math.sin(now / RING_PULSE * 2 * math.pi)
		local ring = item.ring:FindFirstChild("Ring")
		if ring and ring:IsA("Frame") and not still then
			(ring :: Frame).Size = UDim2.fromScale(0.8 + 0.2 * pulse, 0.8 + 0.2 * pulse)
		end
		if BowDrag.active() then
			item.ring.Enabled = false -- a bow is in the player's hand: nothing moves under it
			continue
		end
		item.ring.Enabled = not LiveFlags.isOn("calmTips")
		local toCat = item.cat:GetPivot().Position - eye.Position
		local depth = BowFrontRules.depth(toCat:Dot(eye.LookVector))
		local spot = BowFrontRules.screen(item.index, item.count, camera.ViewportSize)
		local ray = camera:ViewportPointToRay(spot.X, spot.Y)
		local along = ray.Direction:Dot(eye.LookVector)
		if along < 0.05 then
			continue
		end
		local position = ray.Origin
			+ ray.Direction * (depth / along)
			+ eye.UpVector * BowFrontRules.bob(now, still)
		local scale = BowFrontRules.scale(depth, camera.FieldOfView)
		local look = item.button:FindFirstChild(BowDrag.LOOK_NAME)
		if
			look
			and look:IsA("Model")
			and (item.scale == nil or math.abs(item.scale :: number - scale) > 0.02)
		then
			local model = look :: Model
			if item.look ~= model then
				item.look = model
				item.was = model:GetScale()
			end
			item.scale = scale
			model:ScaleTo(scale)
		end
		local across = scale * BowFrontRules.BASE_WIDTH * BowFrontRules.RING
		item.ring.Size = UDim2.fromScale(across, across)
		-- the button's front (its look vector) faces the camera, as it faced the player beside the tub
		item.place(item.button, CFrame.lookAt(position, position - eye.LookVector, eye.UpVector))
	end
end

function BowFront.hold(
	button: BasePart,
	index: number,
	count: number,
	cat: Model,
	place: (BasePart, CFrame) -> ()
)
	for at = #held, 1, -1 do
		if held[at].button == button then
			drop(held[at])
			table.remove(held, at)
		end
	end
	table.insert(held, {
		button = button,
		index = index,
		count = count,
		cat = cat,
		place = place,
		ring = makeRing(button),
		scale = nil,
		look = nil,
		was = nil,
	})
	if frame == nil then
		frame = RunService.RenderStepped:Connect(step)
	end
	step()
end

function BowFront.release()
	for _, item in held do
		drop(item)
	end
	held = {}
	if frame then
		frame:Disconnect()
		frame = nil
	end
end

return BowFront
