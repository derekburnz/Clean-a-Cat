--!strict
-- AutoWalk: a walk the game takes the player on (switch nextCatCarry, issue 3127): from the feet to a spot, along the
-- corners the floor trail would draw (FloorTrail.way: through the doorway and round the counter), with Humanoid
-- MoveTo. It never holds the controls: the moment the player moves the stick or keys, jumps, or a window takes the
-- screen (ProximityPromptService off), the walk ends and the player has the character back. CarryRules has the rules.
--
--   AutoWalk.go(target, stand, still, onArrive, onStop?)   one walk at a time; a new one ends the last
--   AutoWalk.stop()                                        ends the walk now (onStop, if it was given)
--   AutoWalk.walking()
--
-- `still` is asked every frame and the walk ends quietly (with onStop) once it says false, so a walk never outlives
-- what it was for. `onArrive` also runs when the way is blocked or the walk runs past its time, as the Take tap's walk
-- up does: the caller's ask then goes from where the player stands, and the server's reach check decides.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CarryRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CarryRules"))
local FloorTrail = require(script.Parent:WaitForChild("FloorTrail"))

local AutoWalk = {}

local player = Players.LocalPlayer
local current: (() -> ())? = nil -- ends the walk under way (with its onStop)
local controls: any = nil

-- The controls' move vector (Roblox's PlayerModule): what the stick or keys ask for now. Zero when it cannot be read.
local function moveVector(): Vector3
	if controls == nil then
		local scripts = player:FindFirstChild("PlayerScripts")
		local module = if scripts then scripts:FindFirstChild("PlayerModule") else nil
		if module == nil or not module:IsA("ModuleScript") then
			return Vector3.zero
		end
		local ok, found = pcall(function(): any
			return (require(module :: ModuleScript) :: any):GetControls()
		end)
		if not ok or found == nil then
			return Vector3.zero
		end
		controls = found
	end
	local ok, move = pcall(function(): any
		return controls:GetMoveVector()
	end)
	return if ok and typeof(move) == "Vector3" then move else Vector3.zero
end

-- Whether the player is taking over now: a move, a jump, or a window up.
local function takingOver(humanoid: Humanoid): boolean
	local jumping = humanoid.Jump or humanoid:GetState() == Enum.HumanoidStateType.Jumping
	return CarryRules.walkStops(moveVector(), jumping, ProximityPromptService.Enabled)
end

function AutoWalk.walking(): boolean
	return current ~= nil
end

function AutoWalk.stop()
	local stop = current
	if stop then
		stop()
	end
end

function AutoWalk.go(
	target: Vector3,
	stand: number,
	still: () -> boolean,
	onArrive: () -> (),
	onStop: (() -> ())?
)
	AutoWalk.stop()
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if humanoid == nil or root == nil or not root:IsA("BasePart") then
		if onStop then
			onStop()
		end
		return
	end
	local body = root :: BasePart
	local walker = humanoid :: Humanoid
	local corners = FloorTrail.way(body.Position, target)
	local points: { Vector3 } = {}
	for i = 2, #corners - 1 do
		table.insert(points, corners[i])
	end
	table.insert(points, CarryRules.walkEnd(corners, stand))
	local flat = Vector3.new(target.X, body.Position.Y, target.Z)
	local function face()
		if (flat - body.Position).Magnitude > 0.1 then
			body.CFrame = CFrame.lookAt(body.Position, flat)
		end
	end
	local last = points[#points]
	if
		#points == 1
		and Vector3.new(last.X - body.Position.X, 0, last.Z - body.Position.Z).Magnitude < 0.5
	then
		face()
		onArrive()
		return
	end
	local length = 0
	local from = body.Position
	for _, p in points do
		length += Vector3.new(p.X - from.X, 0, p.Z - from.Z).Magnitude
		from = p
	end
	local deadline = os.clock() + CarryRules.walkSeconds(length, walker.WalkSpeed)
	local leg = 0
	local done = false
	local links: { RBXScriptConnection } = {}
	local stopper: (() -> ())? = nil
	local function finish(arrived: boolean)
		if done then
			return
		end
		done = true
		for _, link in links do
			link:Disconnect()
		end
		if current == stopper then
			current = nil
		end
		if arrived then
			face()
			onArrive()
			return
		end
		-- a walk the player did not take over still has a MoveTo under way: end it where they stand
		if
			player.Character == character
			and walker.Parent ~= nil
			and moveVector().Magnitude <= CarryRules.MOVE_DEAD
		then
			walker:MoveTo(body.Position)
		end
		if onStop then
			onStop()
		end
	end
	stopper = function()
		finish(false)
	end
	local function nextLeg()
		leg += 1
		if leg > #points then
			finish(true)
			return
		end
		walker:MoveTo(points[leg])
	end
	current = stopper
	table.insert(
		links,
		walker.MoveToFinished:Connect(function(_reached: boolean)
			if done then
				return
			end
			-- a move of the stick also ends a MoveTo: never start the next leg against the player
			if takingOver(walker) or not still() then
				finish(false)
				return
			end
			-- reached, or blocked at a corner (MoveTo's own time ran out): on to the next leg
			nextLeg()
		end)
	)
	table.insert(
		links,
		RunService.Heartbeat:Connect(function()
			if done then
				return
			end
			if
				player.Character ~= character
				or walker.Health <= 0
				or not still()
				or takingOver(walker)
			then
				finish(false)
			elseif os.clock() > deadline then
				finish(true) -- the way is blocked: the ask goes from here, as the Take tap's walk does
			end
		end)
	)
	nextLeg()
end

return AutoWalk
