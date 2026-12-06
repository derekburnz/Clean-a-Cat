--!strict
-- CustomerLeave: a customer whose cat's heart bar ran out turns round and walks off with the cat, head low, and
-- fades away (Moments.CatLeft, issue #528). The server redraws the line a moment later and the real figure goes, so
-- this walks a client-only copy instead. The copy keeps its asset name, so CustomerMotion swings its legs, and its
-- HeartFill stays 0, so the cat in the carrier keeps the leaving pose (CatPose.applyMood) and the customer's head
-- hangs (CustomerPose.mood). Kind to young players: no sad face or cloud, just a short calm exit.
--
-- The way out (#570): a quarter turn to their right and straight out sideways, off the line, as they set off. The
-- line is redrawn at once and the next customer steps up into the spot from behind, so the copy never walks back
-- down the line through them; it starts moving on the first frame and is a body's width clear in about half a second.
--
-- Client only and cosmetic: the copy has no tags and nothing on it collides, catches a ray or touches. Gone in
-- LEAVE_SECONDS. With Reduced Motion it fades where it stands.
--
-- API
--   CustomerLeave.leave(figure, happy?)  walks a copy of `figure` away; `happy` (OwnerPickup, switch ownerPickup)
--                                        keeps their heart full, so they leave smiling with their clean cat
--   CustomerLeave.walkOff(figure, state?, happy?)  (switch flatCustomers, issue 1579) the same exit for a figure
--                                        this device owns (CustomerFigure): no copy, the figure itself walks off
--                                        and is destroyed at the end, so the caller stops stepping it
--   CustomerLeave.at(t) -> (turn, walked, seen)   pure: at `t` seconds, how far round (0 to 1 of the quarter
--                                                 turn), how far walked sideways (studs) and how see-through (0 to 1)
--   CustomerLeave.yaw(back) -> number             pure: the turn in radians: the quarter turn, or (walkAround) half
--                                                 round to walk straight away from the counter
--
-- (switch walkAround, issue 1723, the leaving half; Derek 2026-12-04: "also make it the same with leaving") The
-- quarter turn sent a customer at the counter line sideways through the neighbours on that side. With the switch on
-- (WalkRules.AROUND_FLAG, the same one that walks joiners round the line) the way out is WalkRules.wayOut: sideways
-- when nobody stands within CLEAR of the first OUT_REACH studs that way, else straight back from the counter.
local CollectionService = game:GetService("CollectionService")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local WalkRules = require(Shared:WaitForChild("WalkRules"))

local CatMotion = require(script.Parent:WaitForChild("CatMotion"))
local CustomerFigure = require(script.Parent:WaitForChild("CustomerFigure"))
local CustomerMotion = require(script.Parent:WaitForChild("CustomerMotion"))
local Effects = require(script.Parent)

local CustomerLeave = {}

CustomerLeave.TURN_SECONDS = 0.3
CustomerLeave.RAMP_SECONDS = 0.3 -- from standing to walking pace, while turning
CustomerLeave.WALK_SPEED = 3.2 -- studs a second, a calm walk (CustomerPose swings fully from 2.5)
CustomerLeave.SIDE = -1 -- the turn: -1 a quarter to their right (away from the window seats), 1 to their left
CustomerLeave.LEAVE_SECONDS = 2.6
CustomerLeave.FADE_SECONDS = 0.7 -- the last part of the walk
CustomerLeave.STILL_FADE = 0.5 -- Reduced Motion: fades in place over this
local FOLDER_NAME = "CleanACat_Fx_Leaving"
CustomerLeave.NEAR = 30 -- studs: the customers this near the leaver are the ones the way out looks at

-- (switch walkTurn, issue 1507) the copy set off along its way out on the first frame while the quarter turn took
-- TURN_SECONDS, so it began by sliding sideways. With `turnFirst` the walk starts WALK_AFTER later, when most of the
-- turn is done.
CustomerLeave.WALK_AFTER = 0.2

function CustomerLeave.at(t: number, turnFirst: boolean?): (number, number, number)
	local turnFor = CustomerLeave.TURN_SECONDS
	local u = math.clamp(t / turnFor, 0, 1)
	local turn = u * u * (3 - 2 * u)
	local seenAt = t
	if turnFirst then
		t -= CustomerLeave.WALK_AFTER
	end
	-- they set off as they turn, speeding up over RAMP_SECONDS, so the spot is clear for the next customer at once
	local ramp = CustomerLeave.RAMP_SECONDS
	local walked = if t <= 0
		then 0
		elseif t < ramp then CustomerLeave.WALK_SPEED * t * t / (2 * ramp)
		else CustomerLeave.WALK_SPEED * (t - ramp / 2)
	local fadeFrom = CustomerLeave.LEAVE_SECONDS - CustomerLeave.FADE_SECONDS
	local seen = math.clamp((seenAt - fadeFrom) / CustomerLeave.FADE_SECONDS, 0, 1)
	return turn, walked, seen
end

function CustomerLeave.yaw(back: boolean): number
	return CustomerLeave.SIDE * (if back then math.pi else math.pi / 2)
end

-- (walkAround) The turn for a customer leaving from `start`: the quarter turn, or half round when someone stands in
-- the way out to that side. `leaver` is left out of the customers looked at.
local function wayYaw(start: CFrame, leaver: Instance?): number
	if not LiveFlags.isOn(WalkRules.AROUND_FLAG) then
		return CustomerLeave.yaw(false)
	end
	local at = start.Position
	local others: { Vector3 } = {}
	for _, item in CollectionService:GetTagged(WalkRules.TAG) do
		if item ~= leaver and item:IsA("Model") and item:IsDescendantOf(Workspace) then
			local where = (item :: Model):GetPivot().Position
			if (where - at).Magnitude <= CustomerLeave.NEAR then
				table.insert(others, where)
			end
		end
	end
	local side = (start * CFrame.Angles(0, CustomerLeave.yaw(false), 0)).LookVector
	local flatSide = Vector3.new(side.X, 0, side.Z)
	local look = start.LookVector
	local back = Vector3.new(-look.X, 0, -look.Z)
	if flatSide.Magnitude < 1e-3 or back.Magnitude < 1e-3 then
		return CustomerLeave.yaw(false)
	end
	local sideways = flatSide.Unit
	local way = WalkRules.wayOut(at, sideways, back.Unit, others)
	return CustomerLeave.yaw(way ~= sideways)
end

local function folder(): Folder
	local found = Workspace:FindFirstChild(FOLDER_NAME)
	if found and found:IsA("Folder") then
		return found :: Folder
	end
	local made = Instance.new("Folder")
	made.Name = FOLDER_NAME
	made.Parent = Workspace
	return made
end

local function quiet(copy: Model): { BasePart }
	local parts: { BasePart } = {}
	for _, d in copy:GetDescendants() do
		for _, tag in CollectionService:GetTags(d) do
			CollectionService:RemoveTag(d, tag)
		end
		if d:IsA("BasePart") then
			local p = d :: BasePart
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			table.insert(parts, p)
		elseif
			d:IsA("ProximityPrompt")
			or d:IsA("ClickDetector")
			or d:IsA("Script")
			or d:IsA("LocalScript")
		then
			d:Destroy()
		end
	end
	for _, tag in CollectionService:GetTags(copy) do
		CollectionService:RemoveTag(copy, tag)
	end
	return parts
end

local function fade(parts: { BasePart }, seen: number)
	for _, p in parts do
		p.LocalTransparencyModifier = seen
	end
end

function CustomerLeave.leave(figure: Model, happy: boolean?)
	if not figure:IsDescendantOf(Workspace) then
		return
	end
	local wasArchivable = figure.Archivable
	figure.Archivable = true
	local ok, made = false, nil :: Model?
	-- (switch catRest, issue 1516) the packed cat is put at rest before it is seated and copied: the server has just
	-- cleared its idle mark, so it is half way out of its pose, and the copy kept that for the whole walk off
	CatMotion.atRest(figure, function()
		-- the cat packed back into the carrier was placed by the server where it keeps the figure, on the pavement; seat
		-- it in the carrier as this device draws the figure first, or the copy carries it 16 studs off (issue 871)
		for _, item in figure:GetDescendants() do
			if item.Name == "PackedCat" and item:IsA("Model") and item.Parent then
				local seat = (item.Parent :: Instance):FindFirstChild("CatSeat", true)
				if seat and seat:IsA("Attachment") then
					(item :: Model):PivotTo((seat :: Attachment).WorldCFrame)
				end
			end
		end
		-- cloned at rest, so the copy's own rig starts from the server's pose and turns the arm out round the packed cat
		CustomerMotion.atRest(figure, function()
			ok, made = pcall(function(): Model?
				return figure:Clone() :: Model
			end)
		end)
	end)
	figure.Archivable = wasArchivable
	local cloned: Model? = if ok then made else nil
	if cloned == nil then
		return
	end
	local copy = cloned :: Model
	local parts = quiet(copy)
	copy:SetAttribute("HeartFill", if happy then 1 else 0)
	local start = figure:GetPivot()
	local yaw = wayYaw(start, figure)
	copy:PivotTo(start)
	copy.Parent = folder()
	-- the real figure stays until the server's Destroy reaches this client; take it out of this client's world in the
	-- same frame so there is only one (B4 on #571: a hide by LocalTransparencyModifier can be undone for a frame by
	-- the walk-in's own show). The server's Destroy still follows; nothing else holds the figure.
	figure.Parent = nil

	local still = Effects.reducedMotion()
	local turnFirst = LiveFlags.isOn(WalkRules.TURN_FLAG)
	local began = os.clock()
	local connection: RBXScriptConnection? = nil
	connection = RunService.PreRender:Connect(function()
		local t = os.clock() - began
		local finished = if still
			then t >= CustomerLeave.STILL_FADE
			else t >= CustomerLeave.LEAVE_SECONDS
		if finished or copy.Parent == nil then
			if connection then
				connection:Disconnect()
			end
			copy:Destroy()
			return
		end
		if still then
			fade(parts, t / CustomerLeave.STILL_FADE)
			return
		end
		local turn, walked, seen = CustomerLeave.at(t, turnFirst)
		-- a quarter turn and straight out sideways, off the line (never back down it: #570); (walkAround) or half
		-- round and straight back when someone stands that side
		local out = start * CFrame.Angles(0, yaw, 0)
		local facing = start * CFrame.Angles(0, yaw * turn, 0)
		copy:PivotTo(facing + out.LookVector * walked)
		fade(parts, seen)
	end)
end

-- (switch flatCustomers, issue 1579) A figure this device built needs no copy: nothing else writes to it, so the
-- figure itself turns and walks off, drawn whole each frame by CustomerFigure, and is destroyed at the end. The
-- caller hands it over and stops stepping it. `state` is what it was last drawn with (so a carrier stays in hand).
function CustomerLeave.walkOff(
	figure: CustomerFigure.Figure,
	state: CustomerFigure.State?,
	happy: boolean?
)
	if figure.gone then
		return
	end
	local start: CFrame = figure.ground or figure.model:GetPivot()
	local yaw = wayYaw(start, figure.model)
	local still = Effects.reducedMotion()
	local turnFirst = LiveFlags.isOn(WalkRules.TURN_FLAG)
	local own: CustomerFigure.State = {
		speed = 0,
		carrying = if state then state.carrying else nil,
		armIn = if state then state.armIn else nil,
		heart = if happy then 1 else 0,
		leaving = true,
		reduced = still,
	}
	local began = os.clock()
	local last, lastWalked = began, 0
	local connection: RBXScriptConnection? = nil
	connection = RunService.PreRender:Connect(function()
		local now = os.clock()
		local t = now - began
		local finished = if still
			then t >= CustomerLeave.STILL_FADE
			else t >= CustomerLeave.LEAVE_SECONDS
		if finished or figure.gone then
			if connection then
				connection:Disconnect()
			end
			CustomerFigure.destroy(figure)
			return
		end
		if still then
			CustomerFigure.step(figure, start, own)
			fade(figure.parts, t / CustomerLeave.STILL_FADE)
			return
		end
		local turn, walked, seen = CustomerLeave.at(t, turnFirst)
		local dt = now - last
		if dt > 0 then
			own.speed = (walked - lastWalked) / dt
		end
		last, lastWalked = now, walked
		local out = start * CFrame.Angles(0, yaw, 0)
		local facing = start * CFrame.Angles(0, yaw * turn, 0)
		CustomerFigure.step(figure, facing + out.LookVector * walked, own)
		fade(figure.parts, seen)
	end)
end

return CustomerLeave
