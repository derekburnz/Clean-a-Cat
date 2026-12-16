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
--
-- (switch walkSteady, issue 3213) With that switch on only a real move of the stick or keys, or a window, ends the
-- walk (Shared/WalkSteadyRules): a jump does not, touch auto jump is off for the walk, and a leg whose MoveTo a
-- brush of the stick ended is sent again once the stick is at rest.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CarryRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CarryRules"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local WalkSteadyRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WalkSteadyRules"))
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
	-- (switch walkSteady) read once a walk: `heldFor` seconds the stick has been off rest, `idleFor` seconds the
	-- character has stood still mid leg, `lost` once the leg's MoveTo ended short, `tries` legs sent again
	local steady = LiveFlags.isOn(WalkSteadyRules.FLAG)
	local state = { heldFor = 0, idleFor = 0, lost = false, tries = 0, legAt = os.clock() }
	local autoJump = walker.AutoJumpEnabled
	if steady then
		walker.AutoJumpEnabled = false -- touch auto jump: a hop at the tub's rim is not the player's
	end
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
		if steady and walker.Parent ~= nil then
			walker.AutoJumpEnabled = autoJump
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
	local function send()
		state.legAt = os.clock()
		state.idleFor = 0
		state.lost = false
		walker:MoveTo(points[leg])
	end
	local function nextLeg()
		leg += 1
		if leg > #points then
			finish(true)
			return
		end
		send()
	end
	-- (walkSteady) studs, flat, from the feet to this leg's corner
	local function left(): number
		local to = points[leg]
		return Vector3.new(to.X - body.Position.X, 0, to.Z - body.Position.Z).Magnitude
	end
	current = stopper
	table.insert(
		links,
		walker.MoveToFinished:Connect(function(_reached: boolean)
			if done then
				return
			end
			if steady then
				-- short of the corner and not out of time: a brush of the stick ended it. The frame loop sends
				-- the leg again once the stick is at rest, or ends the walk if the move was real.
				if
					WalkSteadyRules.again(true, left(), os.clock() - state.legAt, state.tries)
				then
					state.lost = true
				elseif not still() then
					finish(false)
				else
					nextLeg()
				end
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
		RunService.Heartbeat:Connect(function(dt: number)
			if done then
				return
			end
			if steady then
				local move = moveVector()
				state.heldFor = WalkSteadyRules.held(move, state.heldFor, dt)
				if
					player.Character ~= character
					or walker.Health <= 0
					or not still()
					or WalkSteadyRules.stops(
						true,
						move,
						state.heldFor,
						false,
						ProximityPromptService.Enabled
					)
				then
					finish(false)
				elseif os.clock() > deadline then
					finish(true)
				elseif move.Magnitude <= CarryRules.MOVE_DEAD then
					-- the stick is at rest: a leg that was lost, or a character standing still mid leg, walks on
					state.idleFor = if walker.MoveDirection.Magnitude < 0.05
						then state.idleFor + dt
						else 0
					if
						(state.lost or state.idleFor >= WalkSteadyRules.STALL_SECONDS)
						and WalkSteadyRules.again(
							true,
							left(),
							os.clock() - state.legAt,
							state.tries
						)
					then
						state.tries += 1
						send()
					elseif
						state.idleFor >= WalkSteadyRules.STALL_SECONDS
						and left() <= WalkSteadyRules.NEAR
					then
						nextLeg() -- at the corner with no word from MoveTo
					end
				end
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
