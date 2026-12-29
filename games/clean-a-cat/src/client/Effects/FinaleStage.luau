--!strict
-- FinaleStage: the stage of the Main Quest's final scene (switch finaleShow, issue 5136; FinaleShowRules has Derek's
-- words and every number). The dream spa comes from the server into this player's own PlayerGui (FinaleShowService).
-- For the scene it stands high over the town, where only this device draws it: a plain Level 1 spa from the street, then
-- its pieces drop in wave by wave and the paint runs over it, until it is Level 3; inside, the cats hop. Afterwards it is
-- thrown away. Nothing real is moved or hidden.
--
--   FinaleStage.coming(still) -> boolean   the dream spa is still on its way (at most FinaleShowRules.WAIT seconds) or
--                                          still going up on the stage, a few pieces a frame (issue 5189: all of it in
--                                          the scene's first frame took 91 ms on a fast PC)
--   FinaleStage.open(still) -> Stage?      stands it on the stage; nil when it never came. still: Reduced Motion, the
--                                          finished spa at once and nothing hops
--     stage.step(t, shot, along) -> CFrame moves it to t seconds into the scene; where the camera is
--     stage.close()                        throws it away
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local FinaleShowRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FinaleShowRules"))

local BuildMoment = require(script.Parent:WaitForChild("BuildMoment"))
local Effects = require(script.Parent)

local FinaleStage = {}

FinaleStage.HOP = 0.7 -- studs a cat hops

export type Stage = {
	step: (t: number, shot: string, along: number) -> CFrame,
	close: () -> (),
}
type Piece = { model: Model, home: CFrame, wave: number, landed: boolean }
type Paint = { part: BasePart, was: Color3, new: Color3 }

-- The dream spa on the stage; `done` once every piece is there.
type Ready = {
	spa: Model,
	pieces: { Piece },
	cats: { { model: Model, home: CFrame } },
	paints: { Paint },
	done: boolean,
}

local askedAt: number? = nil
local ready: Ready? = nil

local function holder(): Instance?
	local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	return if gui then gui:FindFirstChild(FinaleShowRules.GUI) else nil
end

-- The dream spa once every part of it is here.
local function arrived(): Model?
	local from = holder()
	local spa = if from then from:FindFirstChild(FinaleShowRules.MODEL) else nil
	local want = if from then from:GetAttribute(FinaleShowRules.PARTS) else nil
	if spa == nil or not spa:IsA("Model") or type(want) ~= "number" then
		return nil
	end
	local have = 0
	for _, item in spa:GetDescendants() do
		if item:IsA("BasePart") then
			have += 1
		end
	end
	return if have >= want then spa :: Model else nil
end

-- Calls `each` for every one of `items`, about PER_FRAME parts a frame, so no frame has to draw or drop the whole spa.
local function spread(items: { Instance }, each: (item: Instance) -> ())
	local parts = 0
	for _, item in items do
		parts += #item:GetDescendants() + 1
		each(item)
		if parts >= FinaleShowRules.PER_FRAME then
			parts = 0
			RunService.Heartbeat:Wait()
		end
	end
end

-- Stands `spa` on the stage in its plain Level 1 look, far over the town, while the player still plays. The pieces of
-- the waves stay out of the world until they fall. `still`: it goes up finished, in its last colours.
local function prepare(spa: Model, still: boolean): Ready
	local made: Ready =
		{ spa = Instance.new("Model"), pieces = {}, cats = {}, paints = {}, done = false }
	made.spa.Name = FinaleShowRules.MODEL
	made.spa.Parent = Workspace
	local function stand(item: Instance)
		local all: { Instance } = item:GetDescendants()
		table.insert(all, item)
		for _, inner in all do
			local was = inner:GetAttribute(FinaleShowRules.WAS)
			if not still and inner:IsA("BasePart") and typeof(was) == "Color3" then
				local part = inner :: BasePart
				table.insert(made.paints, { part = part, was = was, new = part.Color })
				part.Color = was
			end
		end
		local wave = item:GetAttribute(FinaleShowRules.WAVE)
		if not still and item:IsA("Model") and type(wave) == "number" then
			local model = item :: Model
			table.insert(
				made.pieces,
				{ model = model, home = model:GetPivot(), wave = wave, landed = false }
			)
			model.Parent = nil
			return
		end
		if item:IsA("Model") and item:GetAttribute(FinaleShowRules.HOP) then
			table.insert(made.cats, { model = item :: Model, home = (item :: Model):GetPivot() })
		end
		local on: Instance = item
		on.Parent = made.spa
	end
	task.spawn(function()
		spread(spa:GetChildren(), stand)
		made.done = true
	end)
	return made
end

function FinaleStage.coming(still: boolean): boolean
	if ready then
		return not ready.done
	end
	local spa = arrived()
	if spa then
		ready = prepare(spa, still)
		return true
	end
	local since = askedAt or os.clock()
	askedAt = since
	return os.clock() - since < FinaleShowRules.WAIT
end

function FinaleStage.open(still: boolean): Stage?
	askedAt = nil
	local made = ready
	ready = nil
	if made == nil then
		return nil
	end
	local spa, pieces, cats, paints = made.spa, made.pieces, made.cats, made.paints
	local painted = 0
	local function paint(share: number)
		if share == painted then
			return
		end
		painted = share
		for _, entry in paints do
			entry.part.Color = entry.was:Lerp(entry.new, share)
		end
	end
	local function drop(t: number)
		local sounded = false
		for _, piece in pieces do
			local fall = FinaleShowRules.fall(piece.wave, t)
			if piece.landed or fall == nil then
				continue
			end
			local down = TweenService:GetValue(fall, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			piece.model:PivotTo(piece.home + Vector3.yAxis * FinaleShowRules.FALL * (1 - down))
			if piece.model.Parent == nil then
				piece.model.Parent = spa
			end
			if fall >= 1 then
				piece.landed = true
				local box, size = piece.model:GetBoundingBox()
				Effects.burst(
					BuildMoment.SPARKLE,
					box.Position - Vector3.zAxis * (size.Z / 2 + 0.5)
				)
				if not sounded then
					sounded = true
					BuildMoment.audioPlay(BuildMoment.THUD, nil)
				end
			end
		end
		paint(FinaleShowRules.fall(FinaleShowRules.PAINT_WAVE, t) or 0)
	end
	-- a weak phone moves two of the cats, not all of them
	local hopping = if Effects.tier() == "low" then 2 else #cats
	return {
		step = function(t: number, shot: string, along: number): CFrame
			if not still then
				drop(t)
				if shot == "room" then
					for index = 1, math.min(hopping, #cats) do
						local cat = cats[index]
						local up = FinaleShowRules.hop(index, t) * FinaleStage.HOP
						cat.model:PivotTo(cat.home + Vector3.yAxis * up)
					end
				end
			end
			return FinaleShowRules.pose(if shot == "room" then "room" else "street", along)
		end,
		close = function()
			local left = spa:GetChildren()
			for _, piece in pieces do
				if piece.model.Parent == nil then
					table.insert(left, piece.model)
				end
			end
			task.spawn(function()
				spread(left, function(item: Instance)
					item:Destroy()
				end)
				spa:Destroy()
			end)
		end,
	}
end

return FinaleStage
