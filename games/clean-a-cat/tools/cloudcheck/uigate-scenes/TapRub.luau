--!nocheck
-- TapRub (issue 5169, switch tapRub): the real ScrubController washes real cats by taps alone, as live's wash switches
-- have it, with touch, mouse and controller presses sent to UserInputService and the gate's pinhole camera on him. New
-- players leave most in the scrub, the foam and the brush, where a tap did nothing. It fails (a script error, which the
-- gate counts) when:
--   * switch on: taps on the mud and the fur do not take him from the scrub to the end of the brush, or a step is over
--     so soon that it was never worked
--   * switch off: taps do move the scrub's bar (the stall is then not what this scene measures)
--   * a hand that rubs washes him faster with the switch on than off
--   * the "hold to clean" hand stands still in the scrub, the foam or the brush, or moves in the rinse
-- Built from BrushHold.luau, which explains the stand-ins.
local h = ...

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local UIShim = h.UIShim
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local ScrubController = UIShim.require(CLIENT .. "Controllers.ScrubController")
local ToolOnCat = UIShim.require(CLIENT .. "Spa.ToolOnCat")
local LiveFlags = UIShim.require("ReplicatedStorage.Shared.LiveFlags")
local Remotes = UIShim.require("ReplicatedStorage.Shared.Remotes")

local WashView = UIShim.require(CLIENT .. "Spa.WashView")
local WashPace = UIShim.require("ReplicatedStorage.Shared.WashPace")
local DirtRules = UIShim.require("ReplicatedStorage.Shared.DirtRules")

local FRAME = 1 / 30
local TAP_EVERY = 10 -- frames from one tap to the next: three a second
local MOST = 30 -- seconds a step may take by taps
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
	"washPace",
	"scrubSpot",
	"scrubFair",
	"scrubGrit",
	"scrubFeel",
	"scrubTurn",
	"mudTurnNow",
	"washSides",
	"brushTurn",
	"turnSure",
	"turnClean",
	"turnWait",
	"starterSlow",
	"foamTurn",
	"dirtSteps",
	"mudSight",
	"lowDirt",
	"dirtLevels",
	"brushQuick",
	"firstLoud",
	"scrubWear",
	"toolsBoard",
	"brushHold",
	"rinseSnap",
	"foamWrap",
	"faceFront",
	"meterFresh",
	"stepOrder",
	"clawPick",
	"washNoWait",
	"toolLevels",
	"rareSteps",
	"perfumeNear",
	"dryHold",
	"drySlow",
	"dryOwn",
	"customers",
}

local function fail(what)
	error("tapRub: " .. what, 0)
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

local catId = 0
-- A customer's cat in the tub: his kind and dirt level, with the hand brush and nothing bought.
local function seat(kind, dirt)
	catId += 1
	local strokes = WashPace.quickStrokes(WashPace.ON.brushStrokes, LiveFlags.isOn)
	UIShim.fire(
		Remotes.event("CatReady").OnClientEvent,
		catId,
		kind,
		DirtRules.needs(kind, dirt),
		{},
		nil,
		strokes,
		dirt,
		false
	)
	advance(4)
	local cat = catModel()
	if cat == nil then
		fail(`no cat model for {kind} in the tub`)
	end
	frame(cat)
	return cat
end

-- The mud a player can see and point at, on the screen.
local function mudInView(cat)
	local camera = workspace.CurrentCamera
	local from = camera.CFrame.Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { cat }
	local out = {}
	for _, piece in cat:GetDescendants() do
		if piece:IsA("Model") and string.find(piece.Name, "_Mud%d+$") then
			local part = piece:FindFirstChildWhichIsA("BasePart", true)
			if part and part.Transparency < 0.95 then
				local hit = workspace:Raycast(from, (part.Position - from) * 2, params)
				if hit and hit.Instance:IsDescendantOf(piece) then
					local at = camera:WorldToScreenPoint(part.Position)
					table.insert(out, at)
				end
			end
		end
	end
	return out
end

-- Taps only: on a patch of mud in view, else over his body.
local function tapper(hand)
	local turn = 0
	return function()
		turn += 1
		if turn % TAP_EVERY ~= 0 then
			return
		end
		local cat = catModel()
		local tap = turn // TAP_EVERY
		local mud = mudInView(cat)
		local at = mud[tap // 3 % math.max(#mud, 1) + 1]
		if at == nil then
			local x1, y1, x2, y2 = rect(cat)
			at = {
				X = x1 + (x2 - x1) * (0.35 + 0.1 * (tap % 4)),
				Y = y1 + (y2 - y1) * (0.3 + 0.1 * (tap // 4 % 5)),
			}
		end
		hand.down(at.X, at.Y)
		hand.up()
	end
end

-- A steady rub over his box in rows, never lifted, the same on every run.
local function rubber(hand)
	local along, way, row = 0.5, 1, 0.2
	return function()
		local x1, y1, x2, y2 = rect(catModel())
		along += way * 0.07
		if along > 0.8 or along < 0.2 then
			along, way = math.clamp(along, 0.2, 0.8), -way
			row = if row > 0.8 then 0.2 else row + 0.1
		end
		hand.move(x1 + (x2 - x1) * along, y1 + (y2 - y1) * row)
	end
end

-- Washes the cat in the tub with `act` a frame until the brush is over: the seconds each step took.
local function washed(act, label)
	local took = { scrub = 0, lather = 0, rinse = 0, brush = 0 }
	local on = "scrub"
	while true do
		local stage = ScrubController.stage()
		if stage ~= "dirty" and stage ~= "bath" and stage ~= "clean" then
			return took
		end
		local _, step = ScrubController.meter()
		on = if stage == "dirty" then "scrub" elseif stage == "clean" then "brush" else step or on
		if took[on] ~= nil then
			took[on] += FRAME
			if took[on] > MOST then
				fail(`{label}: the {on} was not over after {MOST} s, its bar at {ScrubController.meter()}`)
			end
		end
		act()
		advance()
	end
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

local TOUCH, MOUSE = Enum.UserInputType.Touch, Enum.UserInputType.MouseButton1
-- Each kind of press at its own size, as a wash takes the gate some seconds: { name, press }.
local PLAN = {
	[844] = { "phone", TOUCH },
	[1280] = { "mouse", MOUSE },
	[1366] = { "controller", Enum.UserInputType.Gamepad1 },
}

local started = false
-- Runs `body` with the real controller and the gate's camera on him, and always puts both away.
local function staged(body)
	return function()
		h.flag("washView", false)
		local plan = PLAN[workspace.CurrentCamera.ViewportSize.X]
		if plan == nil or LiveFlags.isOn("washView") then
			return -- another size; or dev's switch state, whose wash camera the gate has no stand-in for
		end
		for _, flag in FLAGS do
			h.flag(flag, true)
		end
		UIShim.setProjecting(true)
		local pad = ScrubController.pad
		local realPoint, realFrame = pad.point, workspace.CurrentCamera.CFrame
		local realActive = WashView.active
		WashView.active = function() -- the close-up is up, as in every wash: a press beside him may slide onto him
			return true
		end
		if not started then
			started = true
			remotes()
			task.spawn(ScrubController.Start) -- never waited for: a wait in it would stop the scene unseen
		end
		h.flag("scrubPrototype", true)
		advance(4)
		local ok, why = false, "the scene stopped part way, waiting for something"
		task.spawn(function()
			ok, why = pcall(function()
				local hand = pointer(plan[2])
				pad.point = hand.point
				body(plan[1], hand)
			end)
		end)
		h.flag("scrubPrototype", false)
		advance(4)
		pad.point = realPoint
		WashView.active = realActive
		workspace.CurrentCamera.CFrame = realFrame
		UIShim.setProjecting(false)
		if not ok then
			error(why, 0)
		end
	end
end

return {
	scenes = {
		{
			"TapRubOn",
			staged(function(name, hand)
				h.flag("tapRub", true)
				for _, cat in { { "Galaxy", 1 }, { "Muffin", 2 } } do -- a new player's first two customers' cats
					seat(cat[1], cat[2])
					local took = washed(tapper(hand), `{name}, taps on {cat[1]}`)
					for _, step in { "scrub", "lather", "brush" } do
						if took[step] < 1.5 then
							fail(`{name}: taps did the {step} in {took[step]} s, before it was worked`)
						end
					end
				end
			end),
		},
		{
			"TapRubOff",
			staged(function(name, hand)
				h.flag("tapRub", false)
				seat("Muffin", 2)
				local act = tapper(hand)
				for _ = 1, math.floor(15 / FRAME) do
					act()
					advance()
				end
				local fill, step = ScrubController.meter()
				if step ~= "scrub" or fill > 0 then
					fail(`{name}: with the switch off taps moved the bar ({step} at {fill})`)
				end
			end),
		},
		{
			"TapRubSame",
			staged(function(name, hand)
				local total = {}
				for _, on in { false, true } do
					h.flag("tapRub", on)
					local cat = seat("Muffin", 2)
					local x1, y1, x2, y2 = rect(cat)
					hand.down((x1 + x2) / 2, (y1 + y2) / 2)
					local sum = 0
					for _, seconds in washed(rubber(hand), `{name}, a rub with the switch {on}`) do
						sum += seconds
					end
					hand.up()
					table.insert(total, sum)
				end
				if total[2] < total[1] * 0.85 then
					fail(`{name}: a rub took {total[1]} s without the switch and {total[2]} s with it`)
				end
			end),
		},
		{
			"TapRubHand",
			function()
				if game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_calmTips") then
					return -- dev's switch state: calmTips (issue 5341) replaced this, scene CalmTips; the other sizes check it
				end
				h.flag("tapRub", true)
				h.flag("pressHand", true)
				local gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
				local press = gui:WaitForChild("PressHint"):WaitForChild("Press")
				for _, each in
					{ { "rinse", "bath" }, { "lather", "bath" }, { "brush", "clean" }, { "scrub", "dirty" } }
				do
					local step, stage = each[1], each[2]
					h.UI.setWashStage(stage)
					h.UI.setWashMeter(0, step)
					h.UI.setRestPoint(Vector2.new(300, 200))
					UIShim.advance(3, FRAME)
					local least, most = math.huge, -math.huge
					for _ = 1, 40 do
						UIShim.advance(FRAME, FRAME)
						if not press.Visible then
							fail(`the hand does not show in the {step}`)
						end
						least = math.min(least, press.Position.Y.Offset)
						most = math.max(most, press.Position.Y.Offset)
					end
					if step == "rinse" and most - least > 0 then
						fail("the hand rubs in the rinse, which is a press and hold")
					elseif step ~= "rinse" and most - least < 10 then
						fail(`the hand stands still in the {step}`)
					end
				end
			end,
		},
	},
	close = function()
		h.UI.setRestPoint(nil)
	end,
}
