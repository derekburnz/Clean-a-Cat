--!strict
-- WashShare: while the game's owner spectates this player, this device sends the wash on its screen, so the owner sees
-- what the player sees and where they press (switch ownerSpectateWash, issue 4754; WashWatchRules has what is sent and
-- how often, Spa/WashWatch is the owner's side). The server alone says when (WashWatched). Until it does, this module
-- is one waiting listener: no loop, no input hook, nothing sent. It only reads the wash; the player sees and feels no
-- change. What is on the cat (switch ownerSpectateDirt, issue 4755) is read by Spa/WashLookRead.
--
--   WashShare.start(scrub)       listens for the server's word; `scrub` is ScrubController
--   WashShare.sending() -> boolean
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DirtRules = require(Shared:WaitForChild("DirtRules"))
local DryStepRules = require(Shared:WaitForChild("DryStepRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local WashLookRules = require(Shared:WaitForChild("WashLookRules"))
local WashWatchRules = require(Shared:WaitForChild("WashWatchRules"))

local HandDryer = require(script.Parent:WaitForChild("HandDryer"))
local PerfumeBeat = require(script.Parent:WaitForChild("PerfumeBeat"))
local ToolOnCat = require(script.Parent:WaitForChild("ToolOnCat"))
local WashLookRead = require(script.Parent:WaitForChild("WashLookRead"))
local WashView = require(script.Parent:WaitForChild("WashView"))

local WashShare = {}

local scrub: any = nil
local hooks: { RBXScriptConnection } = {}
local sentAt = -math.huge
local sent: { any }? = nil -- the last wash sent; nil after "no wash"
local catModel: Model? = nil
local cats = 0

-- The press on the screen now: the finger that is down, else the mouse button or the controller's key. `seen` keeps a
-- press shorter than the gap between two washes until one has told of it.
local finger: InputObject? = nil
local down = false
local seen = false
local pressedAt: Vector2? = nil -- where a finger went down or last was, as InputObject.Position

local function presses(input: InputObject): boolean
	local kind = input.UserInputType
	return kind == Enum.UserInputType.Touch
		or kind == Enum.UserInputType.MouseButton1
		or scrub.pad.key(input)
end

local function began(input: InputObject)
	if not presses(input) then
		return
	end
	if input.UserInputType == Enum.UserInputType.Touch then
		if finger ~= nil then
			return -- a second finger: the first one does the work
		end
		finger = input
		pressedAt = Vector2.new(input.Position.X, input.Position.Y)
	end
	down, seen = true, true
end

local function moved(input: InputObject)
	if input == finger then
		pressedAt = Vector2.new(input.Position.X, input.Position.Y)
	end
end

local function ended(input: InputObject)
	if input.UserInputType == Enum.UserInputType.Touch then
		if input ~= finger then
			return
		end
		finger = nil
	elseif not presses(input) then
		return
	end
	down = false
end

-- Where the pointer is, as a slope from the middle of the camera's view, or nil with none on the screen.
local function aimNow(camera: Camera): Vector2?
	local ray: Ray
	local hand: Vector2? = scrub.pad.point()
	if hand then
		ray = camera:ScreenPointToRay(hand.X, hand.Y)
	elseif UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		return if down or seen then Vector2.zero else nil -- with no wash hand its key presses the middle of the screen
	elseif down or seen then
		local touch = pressedAt
		if touch then
			ray = camera:ScreenPointToRay(touch.X, touch.Y)
		else
			local mouse = UserInputService:GetMouseLocation()
			ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
		end
	elseif UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		local mouse = UserInputService:GetMouseLocation()
		ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	else
		return nil -- a phone with no finger on it
	end
	return WashWatchRules.aim(camera.CFrame:VectorToObjectSpace(ray.Direction))
end

local function flat(way: Vector3): Vector3
	local level = Vector3.new(way.X, 0, way.Z)
	return if level.Magnitude > 1e-3 then level.Unit else Vector3.zAxis
end

-- The wash on the screen now, or nil with none.
local function read(): WashWatchRules.Wash?
	local camera = Workspace.CurrentCamera
	local state = if WashView.active() and not WashView.lentNow() then scrub.watched() else nil
	if camera == nil or state == nil then
		return nil
	end
	local model: Model = state.model
	if model ~= catModel then
		catModel = model
		cats += 1
	end
	local dirt = model:GetAttribute(DirtRules.ATTRIBUTE)
	local seat = model:GetPivot()
	local spot = WashView.framing()
	local beat, beatIn = PerfumeBeat.target()
	local looks: WashLookRules.Look? = nil
	local foam: WashLookRules.Foam? = nil
	local bow: string? = nil
	local bowAt: Vector3? = nil
	if LiveFlags.isOn(WashLookRules.FLAG) then
		looks = WashLookRead.look(model, state.low, state.shaking)
		foam = WashLookRead.foam(model)
		bow, bowAt = WashLookRead.bow(model)
	end
	return {
		id = cats,
		cat = model.Name,
		dirt = if type(dirt) == "number" then dirt else 0,
		at = seat.Position,
		look = flat(seat.LookVector),
		scale = model:GetScale(),
		spot = spot.Position,
		facing = flat(spot.LookVector),
		eye = camera.CFrame.Position,
		view = camera.CFrame.LookVector,
		stage = state.stage,
		plan = state.plan,
		bar = state.bar,
		fill = state.fill,
		tool = state.tool,
		aim = aimNow(camera),
		down = down or seen,
		beat = beat,
		beatIn = math.clamp(beatIn, -10, 10),
		left = (if state.tool == DryStepRules.TOOL then HandDryer.side() else ToolOnCat.side()) < 0,
		looks = looks,
		foam = foam,
		bow = bow,
		bowAt = bowAt,
	}
end

local function send(what: any)
	sentAt = os.clock()
	Remotes.event(WashWatchRules.REPORT_REMOTE):FireServer(what)
end

local function tick()
	local since = os.clock() - sentAt
	if not WashWatchRules.due(since, true) then
		return
	end
	local wash = read()
	if wash == nil then
		if sent ~= nil then
			sent = nil
			send(false) -- the wash is over: once, and then nothing until the next
		end
		return
	end
	local packed = WashWatchRules.pack(wash)
	if WashWatchRules.due(since, not WashWatchRules.same(sent, packed)) then
		sent = packed
		seen = false
		if not down then
			pressedAt = nil
		end
		send(packed)
	end
end

local function stop()
	for _, hook in hooks do
		hook:Disconnect()
	end
	table.clear(hooks)
	WashLookRead.stop()
	sent = nil
	catModel = nil
	finger = nil
	pressedAt = nil
	down, seen = false, false
end

local function begin()
	stop()
	down = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
	table.insert(hooks, UserInputService.InputBegan:Connect(began))
	table.insert(hooks, UserInputService.InputChanged:Connect(moved))
	table.insert(hooks, UserInputService.InputEnded:Connect(ended))
	table.insert(hooks, RunService.Heartbeat:Connect(tick))
end

function WashShare.sending(): boolean
	return #hooks > 0
end

function WashShare.start(scrubController: any)
	scrub = scrubController
	Remotes.event(WashWatchRules.WATCHED_REMOTE).OnClientEvent:Connect(function(watched: boolean)
		if watched == true then
			begin()
		else
			stop()
		end
	end)
end

return WashShare
