--!nocheck
-- BrushHold (issue 4728, switch brushHold; Derek 2026-12-27: "when minigame switches to brush it makes you let go and
-- re hold down left click unlike the brushing off dirt, to foaming, to rinsing off transitions where no need to let go
-- its smooth"): the real ScrubController washes a real cat model, with mouse, touch and controller presses sent to
-- UserInputService and the gate's pinhole camera on him. One press goes down on the mud and is never lifted. It fails
-- (a script error, which the gate counts) when, with the switch on:
--   * the brush bar does not open at 0, or jumps with the first move of the brush step
--   * the held press does not brush the cat to the end of the step
--   * the brush is not the tool in the hand before the first move
--   * on a cat with claws, the press that cut the last claw and is still held does not brush
-- and, with the switch off, when the held press does brush (the bug is then not what this scene measures, and the
-- switch is no rollback) or a new press does not. Nothing is drawn; the scene shows no window.
local h = ...

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local UIShim = h.UIShim
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local ScrubController = UIShim.require(CLIENT .. "Controllers.ScrubController")
local ToolOnCat = UIShim.require(CLIENT .. "Spa.ToolOnCat")
local LiveFlags = UIShim.require("ReplicatedStorage.Shared.LiveFlags")
local Remotes = UIShim.require("ReplicatedStorage.Shared.Remotes")

local FRAME = 1 / 20
local STEP = 0.13 -- of his width the pointer moves in a frame, the same rub at every size
local KIND = "Tabby"
local FLAGS = {
	"washMeter",
	"washTrim",
	"washFinal",
	"barsNeverStick",
	"brushParts",
	"foamSplit",
	"latherFoam",
	"rinseSlow",
	"rinseLocal",
	"foamTidy",
	"rinseNow",
	"clawSnip",
	"clawClear",
	"clawTap",
	"stepsFinish",
	"scrubReach",
	"shakeQuick",
	"washTool",
	"toolOnCat",
	"pawdicure",
}

local function fail(what)
	error("brushHold: " .. what, 0)
end

local function advance(frames)
	UIShim.advance(FRAME * (frames or 1), FRAME)
end

local function catModel()
	local folder = workspace:FindFirstChild("PH_SpaPrototype")
	for _, child in if folder then folder:GetChildren() else {} do
		if child:IsA("Model") and string.find(child.Name, "_Cat_") then
			return child
		end
	end
	return nil
end

-- A finger, a mouse button or a controller trigger: `down`, `move` to a point of the screen, `up`.
local function pointer(kind)
	local at = Vector3.new(0, 0, 0)
	local mine = { UserInputType = kind, KeyCode = Enum.KeyCode.Unknown, Position = at }
	local mouse = {
		UserInputType = Enum.UserInputType.MouseMovement,
		KeyCode = Enum.KeyCode.Unknown,
		Position = at,
	}
	local isPad = kind == Enum.UserInputType.Gamepad1
	if isPad then
		mine.KeyCode = Enum.KeyCode.ButtonR2
	end
	local self = {}
	function self.move(x, y)
		at = Vector3.new(x, y, 0)
		if kind == Enum.UserInputType.Touch then
			mine.Position = at
			UIShim.fire(UIS.InputChanged, mine, false)
		elseif not isPad then
			mouse.Position = at -- as in Roblox, the button's own input stays where it was pressed
			UIShim.fire(UIS.InputChanged, mouse, false)
		end
	end
	function self.down(x, y)
		at = Vector3.new(x, y, 0)
		if not isPad and kind ~= Enum.UserInputType.Touch then
			self.move(x, y)
		end
		mine.Position = at
		UIShim.fire(UIS.InputBegan, mine, false)
	end
	function self.up()
		UIShim.fire(UIS.InputEnded, mine, false)
	end
	function self.onCat()
		local ray = workspace.CurrentCamera:ScreenPointToRay(at.X, at.Y)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { catModel() }
		return workspace:Raycast(ray.Origin, ray.Direction * 200, params) ~= nil
	end
	function self.point() -- the wash hand of a controller
		return if isPad then Vector2.new(at.X, at.Y) else nil
	end
	return self
end

-- The camera a few studs in front of the cat, looking at his middle.
local function frame(cat)
	local box, size = cat:GetBoundingBox()
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 50
	local from = cat:GetPivot().LookVector * (size.Magnitude * 1.3 + 2) + Vector3.new(0, 1, 0)
	camera.CFrame = CFrame.lookAt(box.Position + from, box.Position)
end

local function rect(cat)
	local box, size = cat:GetBoundingBox()
	local camera = workspace.CurrentCamera
	local x1, y1, x2, y2 = math.huge, math.huge, -math.huge, -math.huge
	for _, sx in { -0.5, 0.5 } do
		for _, sy in { -0.5, 0.5 } do
			for _, sz in { -0.5, 0.5 } do
				local p = camera:WorldToScreenPoint(
					box:PointToWorldSpace(Vector3.new(sx * size.X, sy * size.Y, sz * size.Z))
				)
				x1, y1 = math.min(x1, p.X), math.min(y1, p.Y)
				x2, y2 = math.max(x2, p.X), math.max(y2, p.Y)
			end
		end
	end
	return x1, y1, x2, y2
end

-- A rub that never lifts: over the cat's box in rows, one move a frame; in the rinse from puff to puff, as a player
-- aims the shower at the foam still on him. Each call is the next move.
local function rubber(hand)
	local row, along, way, turn = 0.2, 0, 1, 0
	return function()
		local cat = catModel()
		turn += 1
		if ScrubController.stage() == "bath" and select(2, ScrubController.meter()) == "rinse" then
			local puffs = {}
			for _, child in cat:GetChildren() do
				if string.find(child.Name, "^PH_Suds") then
					table.insert(puffs, child)
				end
			end
			-- a few frames on each puff in turn, and rows between them: the aim at a puff on his edge misses him
			local look = math.floor(turn / 6)
			local puff = puffs[look // 2 % math.max(#puffs, 1) + 1]
			if puff and look % 2 == 0 then
				local at = workspace.CurrentCamera:WorldToScreenPoint(puff:GetPivot().Position)
				hand.move(at.X + turn % 2 * 2, at.Y)
				return
			end
		end
		local x1, y1, x2, y2 = rect(cat)
		along += way * STEP
		if along > 0.8 or along < 0.2 then
			along = math.clamp(along, 0.2, 0.8)
			way = -way
			row = if row > 0.8 then 0.2 else row + 0.1
		end
		hand.move(x1 + (x2 - x1) * along, y1 + (y2 - y1) * row)
	end
end

local catId = 0
local function seat(kind, needs)
	catId += 1
	UIShim.fire(Remotes.event("CatReady").OnClientEvent, catId, kind, needs, {}, nil, 5, 1, false)
	advance(4)
	local cat = catModel()
	if cat == nil then
		fail(`no cat model for {kind} in the tub`)
	end
	frame(cat)
	return cat
end

local function meter()
	local fill, step = ScrubController.meter()
	return step, fill or 0
end

-- Rubs with the press held until the wash is at `stage` (the HUD's name: "claws", or "clean" for the brush).
local function rubTo(rub, stage)
	for _ = 1, math.floor(60 / FRAME) do
		if ScrubController.stage() == stage then
			return
		end
		rub()
		advance()
	end
	local step, fill = meter()
	fail(`the {stage} step never came (the bar: {step} at {fill}, stage {ScrubController.stage()})`)
end

local function brushInHand()
	for _, child in workspace:GetChildren() do
		if child:IsA("Model") and string.find(child.Name, "Brush") then
			return true
		end
	end
	return false
end

-- The brush step has just opened under a held press: what the bar does. Returns the seconds to a full bar.
local function brushes(hand, rub, label)
	advance(2)
	if hand.onCat() and not brushInHand() then
		fail(`{label}: the brush was not in the hand before the first move`)
	end
	local step, before = meter()
	if step == "brush" and before ~= 0 then
		fail(`{label}: the brush bar opened at {before}, not 0`)
	end
	before = 0 -- the last step's full bar may still stand; the first rub lets it go
	for index = 1, math.floor(30 / FRAME) do
		rub()
		advance()
		local now
		step, now = meter()
		if ScrubController.stage() ~= "clean" then
			if index * FRAME < 1 then
				fail(`{label}: the brush was over in {index * FRAME} s, before it was seen`)
			end
			return index * FRAME
		end
		if step == "brush" then
			if now - before > 0.25 then -- a stroke is a fifth of the bar
				fail(`{label}: the bar jumped from {before} to {now} in one move`)
			end
			before = now
		end
	end
	fail(`{label}: the held press took the brush bar to {before} in 30 s, not to the end`)
end

local function noBrush(rub, label)
	for _ = 1, math.floor(3 / FRAME) do
		rub()
		advance()
	end
	local step, fill = meter()
	if ScrubController.stage() ~= "clean" or (step == "brush" and fill > 0) then
		fail(`{label}: with the switch off the held press brushed (the bar: {step} at {fill})`)
	end
end

local function clawsDown(hand)
	hand.up()
	for _ = 1, 40 do
		local tip = ScrubController.nextClaw()
		if tip == nil then
			return
		end
		local at = workspace.CurrentCamera:WorldToScreenPoint(tip)
		hand.down(at.X, at.Y)
		advance(3)
		if ScrubController.nextClaw() == nil then
			return -- the last claw: the press stays down
		end
		hand.up()
		advance(3)
	end
	fail("the claws were never all cut")
end

-- A wash takes the gate some 10 seconds, so each kind of press is tried at one size: { kind, claws }.
local TOUCH, MOUSE = Enum.UserInputType.Touch, Enum.UserInputType.MouseButton1
local PLAN = {
	[1280] = { { "mouse", MOUSE, false }, { "mouse", MOUSE, true } },
	[1366] = { { "controller", Enum.UserInputType.Gamepad1, false } },
	[844] = { { "touch", TOUCH, false }, { "touch", TOUCH, true } },
}
local function plan()
	return PLAN[workspace.CurrentCamera.ViewportSize.X] or {}
end

-- Every remote, as the server's NetService makes them.
local function remotes()
	local folder = ReplicatedStorage:FindFirstChild(Remotes.FolderName)
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = Remotes.FolderName
		folder.Parent = ReplicatedStorage
	end
	for _, list in { Remotes.ClientToServer, Remotes.ServerToClient } do
		for _, name in list do
			if folder:FindFirstChild(name) == nil then
				local remote = Instance.new("RemoteEvent")
				remote.Name = name
				remote.Parent = folder
			end
		end
	end
end

local started = false
-- Runs `body` with the real controller and the gate's camera on him, and always puts both away.
local function staged(on, body)
	return function()
		h.flag("washView", false)
		if #plan() == 0 or LiveFlags.isOn("washView") then
			return -- another size; or dev's switch state, whose wash camera the gate has no stand-in for
		end
		for _, flag in FLAGS do
			h.flag(flag, true)
		end
		h.flag("brushHold", on)
		UIShim.setProjecting(true)
		local pad = ScrubController.pad
		local realPoint, realFrame = pad.point, workspace.CurrentCamera.CFrame
		if not started then
			started = true
			remotes()
			task.spawn(ScrubController.Start) -- never waited for: a wait in it would stop the scene unseen
		end
		h.flag("scrubPrototype", true)
		advance(4)
		-- in a thread of its own, so a body that waits for ever fails the scene and does not leave it unread
		local ok, why = false, "the scene stopped part way, waiting for something"
		task.spawn(function()
			ok, why = pcall(body, function(hand)
				pad.point = hand.point
			end)
		end)
		h.flag("scrubPrototype", false)
		advance(4)
		pad.point = realPoint
		workspace.CurrentCamera.CFrame = realFrame
		UIShim.setProjecting(false)
		if not ok then
			error(why, 0)
		end
	end
end

local function start(use, kind, needs)
	local cat = seat(KIND, needs)
	local hand = pointer(kind)
	use(hand)
	local x1, y1, x2, y2 = rect(cat)
	hand.down((x1 + x2) / 2, (y1 + y2) / 2)
	return hand, rubber(hand)
end

return {
	scenes = {
		{
			"BrushHoldOn",
			staged(true, function(use)
				for _, each in plan() do
					local name, kind, claws = each[1], each[2], each[3]
					local hand, rub =
						start(use, kind, if claws then { "smell", "claws" } else { "smell" })
					if claws then
						rubTo(rub, "claws")
						clawsDown(hand)
						rubTo(function() end, "clean")
					else
						rubTo(rub, "clean")
					end
					local seconds =
						brushes(hand, rub, `{name}{if claws then ", after the claws" else ""}`)
					print(`brushHold: {name}, claws {claws}: brushed in {seconds} s with no lift`)
					hand.up()
				end
			end),
		},
		{
			"BrushHoldOff",
			staged(false, function(use)
				local hand, rub = start(use, MOUSE, { "smell" })
				rubTo(rub, "clean")
				noBrush(rub, "mouse")
				hand.up()
				local x1, y1, x2, y2 = rect(catModel())
				hand.down((x1 + x2) / 2, (y1 + y2) / 2)
				brushes(hand, rub, "a new press with the switch off")
				hand.up()
			end),
		},
	},
}
