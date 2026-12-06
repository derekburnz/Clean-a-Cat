--!strict
-- BowTable: the bow step's bows on a little side table (switch bowTable, issue 1720, BowTableRules). Derek,
-- 2026-12-04: "add a little table on the side of minigame scene with the bow on it so they can grab off that
-- instead of it floating".
--
-- ScrubController hands each shown bow button over (BowTable.hold). The table stands beside the tub and each bow
-- sits on one of its stands at scale 1 with a wider tap box and a yellow ring pulsing behind it, so it is easy to
-- find. A bow in the player's hand (BowDrag) flies home to its stand when it is let go off the cat. A button that is
-- hidden again (the bow was put on, the visit ended) is let go by itself, and the table goes with the last one, so
-- nothing has to tell this module the step is over. Client only, cosmetic: the pick is still RequestPickBow.
--
--   BowTable.on() -> boolean
--   BowTable.hold(button, index, count, tub, place) -> boolean   `tub` is the wash tub's CFrame and
--                                                      `place(button, cframe)` ScrubController's placeBow; false
--                                                      when the table's model is not in the place
--   BowTable.release()                                lets every bow go and takes the table away
--   BowTable.stand(parent, tub) -> Model?             (pickTool, issue 1752) the wash tools sit on the same table
--                                                      before the bows do: Spa/PickTool asks for it here and gives it
--                                                      back with BowTable.leave(); the table goes once neither the
--                                                      tools nor a bow use it
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BowTableRules = require(Shared:WaitForChild("BowTableRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local BowDrag = require(script.Parent:WaitForChild("BowDrag"))
local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))

local BowTable = {}

BowTable.FLAG = BowTableRules.FLAG
local RING_NAME = "PH_BowTableRing"
local YELLOW = Color3.fromRGB(255, 214, 51)

type Held = {
	button: BasePart,
	ring: BillboardGui,
	size: Vector3, -- the button's tap box before it sat on the table
	look: Model?, -- the bow model that was scaled, and
	was: number?, -- its scale before
}

local held: { Held } = {}
local tableModel: Model? = nil
local frame: RBXScriptConnection? = nil
local began = os.clock()
local lent = false -- (pickTool) Spa/PickTool has its tools on the table

function BowTable.on(): boolean
	return LiveFlags.isOn(BowTable.FLAG)
end

-- The table beside the tub, made once for the buttons' folder; nil while its model is not in the place.
local function stand(parent: Instance, tub: CFrame): Model?
	local have = tableModel
	if have and have.Parent == parent then
		return have
	end
	if have then
		have:Destroy()
		tableModel = nil
	end
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets then assets:FindFirstChild(BowTableRules.ASSET) else nil
	if asset == nil or not asset:IsA("Model") then
		return nil
	end
	local made = (asset :: Model):Clone() :: Model
	made.Name = BowTableRules.NAME
	for _, piece in made:GetDescendants() do
		if piece:IsA("BasePart") then
			local part = piece :: BasePart
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false -- a press goes through the table to the bow's own tap box
			part.CanTouch = false
		elseif piece:IsA("Script") or piece:IsA("LocalScript") then
			piece:Destroy()
		end
	end
	made:PivotTo(tub * CFrame.new(BowTableRules.OFFSET) * CFrame.Angles(0, BowTableRules.YAW, 0))
	made.Parent = parent
	tableModel = made
	return made
end

local function makeRing(button: BasePart): BillboardGui
	local old = button:FindFirstChild(RING_NAME)
	if old then
		old:Destroy()
	end
	local across = BowTableRules.BOW_SCALE * BowTableRules.RING
	local gui = Instance.new("BillboardGui")
	gui.Name = RING_NAME
	gui.Adornee = button
	gui.LightInfluence = 0
	gui.Size = UDim2.fromScale(across, across)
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
	stroke.Thickness = 3
	stroke.Parent = ring
	ring.Parent = gui
	gui.Parent = button
	return gui
end

local function drop(item: Held)
	if item.ring.Parent then
		item.ring:Destroy()
	end
	if item.button.Parent then
		item.button.Size = item.size
	end
	local look = item.look
	if look and look.Parent and item.was then
		look:ScaleTo(item.was :: number)
	end
end

local function clear()
	if frame then
		frame:Disconnect()
		frame = nil
	end
	if lent then
		return -- (pickTool) the tools still stand on it
	end
	local model = tableModel
	tableModel = nil
	if model then
		model:Destroy()
	end
end

local function step()
	for at = #held, 1, -1 do
		local item = held[at]
		-- hidden again (ScrubController's show sets CanQuery), or gone: the step is over for this bow
		if item.button.Parent == nil or not item.button.CanQuery or not BowTable.on() then
			drop(item)
			table.remove(held, at)
		end
	end
	if #held == 0 then
		clear()
		return
	end
	local size = BowTableRules.pulse(os.clock() - began, Comfort.reducedMotion())
	for _, item in held do
		item.ring.Enabled = not BowDrag.active() -- a bow is in the player's hand: nothing pulses under it
		local ring = item.ring:FindFirstChild("Ring")
		if ring and ring:IsA("Frame") then
			(ring :: Frame).Size = UDim2.fromScale(size, size)
		end
	end
end

function BowTable.hold(
	button: BasePart,
	index: number,
	count: number,
	tub: CFrame,
	place: (BasePart, CFrame) -> ()
): boolean
	for at = #held, 1, -1 do
		if held[at].button == button then
			drop(held[at])
			table.remove(held, at)
		end
	end
	local parent = button.Parent
	local model = if parent then stand(parent, tub) else nil
	local spot = if model
		then model:FindFirstChild(BowTableRules.spotName(index, count), true)
		else nil
	if spot == nil or not spot:IsA("Attachment") then
		return false -- no table in the place: the bow stays where ScrubController put it
	end
	local item: Held = {
		button = button,
		ring = makeRing(button),
		size = button.Size,
		look = nil,
		was = nil,
	}
	local look = button:FindFirstChild(BowDrag.LOOK_NAME)
	if look and look:IsA("Model") then
		local bow = look :: Model
		item.look = bow
		item.was = bow:GetScale()
		bow:ScaleTo(BowTableRules.BOW_SCALE)
	end
	button.Size = Vector3.new(BowTableRules.TAP_WIDTH, BowTableRules.TAP_HEIGHT, button.Size.Z)
	place(button, (spot :: Attachment).WorldCFrame)
	table.insert(held, item)
	if frame == nil then
		frame = RunService.RenderStepped:Connect(step)
	end
	return true
end

function BowTable.release()
	for _, item in held do
		drop(item)
	end
	held = {}
	clear()
end

-- (pickTool) The table beside the tub under `parent`, for the wash tools; nil while its model is not in the place.
function BowTable.stand(parent: Instance, tub: CFrame): Model?
	local model = stand(parent, tub)
	lent = model ~= nil
	return model
end

-- (pickTool) The tools are off the table: it goes unless a bow sits on it.
function BowTable.leave()
	lent = false
	if #held == 0 then
		clear()
	end
end

return BowTable
