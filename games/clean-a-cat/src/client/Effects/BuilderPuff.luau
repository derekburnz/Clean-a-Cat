--!strict
-- BuilderPuff: the builder comes and goes cleanly (switch builderAway, issues 2493 and 2575). With the switch on the
-- server draws the builder by the board only while he has a build, and a few seconds after it (BuilderAwayRules).
-- This is the client half, own plot only, cosmetic: it decides nothing. Derek, 2026-12-09: "I just see buggy
-- teleporting of builder when builds finish make sure its polished with proper vfx/animation and clean and working".
--
--   arrive   the real builder's Building mark turns on: a puff of dust at his feet by the board (BuilderRounds then
--            walks his copy over to the build)
--   idle     while his Building mark is off (the server's few seconds after a build) the real builder is hidden on
--            this device (LocalTransparencyModifier, which nobody else here sets on him), so he never stands idle
--   leave    a copy of him handed over with `hand` (by BuilderRounds when his build ends, or by BuildMoment when the
--            finish moment ends) walks back to the board, then goes in a puff. `take` gives that copy back to whoever
--            needs a builder next (a new build, a finish moment), so there is only ever one builder and he never jumps
--   alone    with no copy (builderRounds and the moment both off) the real builder hammers by the board; when his
--            build ends he goes there in a puff
-- Reduced Motion: no puffs, and a handed copy goes at once. With the switch off nothing here runs: `hand` destroys the
-- copy, `take` gives nil, so BuilderRounds and BuildMoment behave as before.
--
--   BuilderPuff.change(was, now) -> "arrive" | "leave" | nil   pure: what a change of seen state means
--   BuilderPuff.walkHome(from, home, t) -> (Vector3, boolean)  pure: where a leaving copy is t seconds into its walk
--                                                              (at its own height), and whether it is home
--   BuilderPuff.on() -> boolean                                the switch, once started
--   BuilderPuff.hand(copy)                                     takes a copy and walks it home
--   BuilderPuff.take() -> Model?                               the leaving copy, which stops leaving; nil if none
--   BuilderPuff.leaving() -> Model?                            (builderOne, issue 4016) the copy walking home now, left
--                                                              as it is; nil if none
--   BuilderPuff.start(isOn)                                    binds once
--
-- Two builders (switch builderTwo, issue 4050; BuilderRounds decides). One copy walks home at a time, as before,
-- unless BuilderRounds says more may (`setMost`): then each handed copy walks home on its own, `take` gives the one
-- nearest to where a builder is needed, and a copy handed over the most takes the oldest one's place.
--   BuilderPuff.setMost(count)                                 how many copies may walk home at once (1 by default)
--   BuilderPuff.isLeaving(copy) -> boolean                     whether this copy is one walking home now
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BuilderPuff = {}

BuilderPuff.FLAG = "builderAway"
BuilderPuff.NAMES = table.freeze({ "Builder", "BuilderKitten" }) :: { string } -- StationService's names
BuilderPuff.FOLDER = "CleanACat_Fx_BuilderRounds" -- BuilderRounds' folder: CustomerMotion keeps walking copies there
BuilderPuff.EVERY = 0.2 -- seconds between looks
BuilderPuff.DUST = "roadDust"
BuilderPuff.PUFFS = 3 -- bursts round his feet
BuilderPuff.SPEED = 5 -- studs a second, BuilderRounds' walk
BuilderPuff.MAX_WALK = 6 -- seconds; a longer way home is walked faster
BuilderPuff.FADE = 0.35 -- seconds he fades as the puff goes up

function BuilderPuff.change(was: boolean?, now: boolean): string?
	if was == nil or was == now then
		return nil
	end
	return if now then "arrive" else "leave"
end

function BuilderPuff.walkHome(from: Vector3, home: Vector3, t: number): (Vector3, boolean)
	local b = Vector3.new(home.X, from.Y, home.Z) -- he keeps his own height; home is on the same floor
	local distance = (b - from).Magnitude
	if distance < 0.05 then
		return b, true
	end
	local seconds = math.min(distance / BuilderPuff.SPEED, BuilderPuff.MAX_WALK)
	local along = math.clamp(t / seconds, 0, 1)
	return from:Lerp(b, along), along >= 1
end

type Leaving = {
	copy: Model,
	from: CFrame,
	home: CFrame?,
	at: number, -- os.clock() the walk began
	fading: number?, -- os.clock() the fade began
}

local switchOn: () -> boolean = function()
	return false
end
local leavings: { Leaving } = {} -- the copies walking home, oldest first: one, or (builderTwo) up to `most()`
local most: () -> number = function()
	return 1
end
local home: CFrame? = nil -- the real builder's last place by the board
local puffAt: (Vector3) -> () = function() end
local reduced: () -> boolean = function()
	return false
end

function BuilderPuff.on(): boolean
	return switchOn()
end

local function folderOut(): Folder
	local found = Workspace:FindFirstChild(BuilderPuff.FOLDER)
	if found and found:IsA("Folder") then
		return found :: Folder
	end
	local made = Instance.new("Folder")
	made.Name = BuilderPuff.FOLDER
	made.Parent = Workspace
	return made
end

local function partsOf(model: Model): { BasePart }
	local list: { BasePart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(list, d :: BasePart)
		end
	end
	return list
end

local function fade(model: Model, seen: number)
	for _, p in partsOf(model) do
		p.LocalTransparencyModifier = 1 - seen
	end
end

function BuilderPuff.setMost(count: () -> number)
	most = count
end

function BuilderPuff.hand(copy: Model)
	-- a copy handed again starts its walk again
	for i = #leavings, 1, -1 do
		if leavings[i].copy == copy or leavings[i].copy.Parent == nil then
			table.remove(leavings, i)
		end
	end
	local room = if switchOn() and not reduced() then math.max(1, most()) - 1 else 0
	while #leavings > room do
		-- one over the most that walk at once takes the oldest one's place
		local oldest = table.remove(leavings, 1) :: Leaving
		oldest.copy:Destroy()
	end
	if not switchOn() or reduced() then
		copy:Destroy()
		return
	end
	copy:SetAttribute("Building", false)
	if copy.Parent == nil or copy.Parent.Name ~= BuilderPuff.FOLDER then
		copy.Parent = folderOut()
	end
	fade(copy, 1)
	table.insert(leavings, { copy = copy, from = copy:GetPivot(), home = home, at = os.clock() })
end

-- The leaving copy nearest `near` (the newest one when no place is given), which stops leaving.
function BuilderPuff.take(near: Vector3?): Model?
	for i = #leavings, 1, -1 do
		if leavings[i].copy.Parent == nil then
			table.remove(leavings, i)
		end
	end
	local best = #leavings
	if near ~= nil then
		local bestGap = math.huge
		for i, l in leavings do
			local gap = (l.copy:GetPivot().Position - near).Magnitude
			if gap < bestGap then
				best, bestGap = i, gap
			end
		end
	end
	if best < 1 then
		return nil
	end
	local l = table.remove(leavings, best) :: Leaving
	fade(l.copy, 1)
	return l.copy
end

function BuilderPuff.leaving(): Model?
	for _, l in leavings do
		if l.copy.Parent ~= nil then
			return l.copy
		end
	end
	return nil
end

function BuilderPuff.isLeaving(copy: Instance): boolean
	for _, l in leavings do
		if (l.copy :: Instance) == copy then
			return true
		end
	end
	return false
end

local bound = false

function BuilderPuff.start(isOn: () -> boolean)
	if bound then
		return
	end
	bound = true
	switchOn = isOn
	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local SpaLayout = require(Shared:WaitForChild("SpaLayout")) :: any
	local Effects = require(script.Parent) :: any
	reduced = function(): boolean
		return Effects.reducedMotion() == true
	end
	puffAt = function(at: Vector3)
		if reduced() then
			return
		end
		for i = 1, BuilderPuff.PUFFS do
			local angle = (i / BuilderPuff.PUFFS) * math.pi * 2
			Effects.burst(BuilderPuff.DUST, at + Vector3.new(math.cos(angle), 0.3, math.sin(angle)))
		end
	end

	local function find(): Model?
		local slot = SpaLayout.slotOf(Players.LocalPlayer)
		local plot = if slot then SpaLayout.plotModel(slot) else nil
		local folder = if plot then plot:FindFirstChild(SpaLayout.STATIONS_FOLDER) else nil
		if folder == nil then
			return nil
		end
		for _, name in BuilderPuff.NAMES do
			local found = folder:FindFirstChild(name)
			if found and found:IsA("Model") then
				return found :: Model
			end
		end
		return nil
	end

	-- the real builder: seen while he has a build; hidden on this device while he only waits to go
	local seen: boolean? = nil
	local hidden: Model? = nil
	local function look()
		local real = find()
		local on = switchOn()
		local working = real ~= nil and real:GetAttribute("Building") == true
		if real then
			home = real:GetPivot()
		end
		local hide = on and real ~= nil and not working
		if hidden and hidden ~= real then
			if hidden.Parent then
				fade(hidden, 1)
			end
			hidden = nil
		end
		if real and hide ~= (hidden == real) then
			fade(real, if hide then 0 else 1)
			hidden = if hide then real else nil
		end
		local now = if on then working else nil
		local what = BuilderPuff.change(seen, now == true)
		seen = if on then now else nil
		if what == nil or home == nil then
			return
		end
		-- a copy walks the builder in and out when there is one; the puff by the board is for him alone
		local copies = Workspace:FindFirstChild(BuilderPuff.FOLDER)
		local walking = copies ~= nil and #copies:GetChildren() > 0 or #leavings > 0
		if what == "arrive" or not walking then
			puffAt((home :: CFrame).Position)
		end
	end

	local looked = 0
	RunService.PreRender:Connect(function()
		local now = os.clock()
		if now - looked >= BuilderPuff.EVERY then
			looked = now
			look()
		end
		for i = #leavings, 1, -1 do
			local l = leavings[i]
			if l.copy.Parent == nil then
				table.remove(leavings, i)
			elseif l.fading then
				local seen01 = 1 - (now - l.fading) / BuilderPuff.FADE
				if seen01 <= 0 then
					l.copy:Destroy()
					table.remove(leavings, i)
				else
					fade(l.copy, seen01)
				end
			else
				local goal = l.home or home
				local there = true
				local cf = l.copy:GetPivot()
				if goal then
					local at, done =
						BuilderPuff.walkHome(l.from.Position, (goal :: CFrame).Position, now - l.at)
					there = done
					local flat = Vector3.new(at.X - cf.Position.X, 0, at.Z - cf.Position.Z)
					cf = if flat.Magnitude > 0.001
						then CFrame.lookAt(at, at + flat.Unit)
						else CFrame.new(at) * cf.Rotation
					l.copy:PivotTo(cf)
				end
				if there then
					l.fading = now
					puffAt(cf.Position)
				end
			end
		end
	end)
end

return BuilderPuff
