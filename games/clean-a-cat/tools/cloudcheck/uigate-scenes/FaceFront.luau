--!nocheck
-- FaceFront (issue 4695, switch faceFront; Derek 2026-12-25: "sometimes during wash cats get stuck on an angle"): the
-- real ScrubController washes real cat models, as in BrushHold.luau. One cat is given up while he is turned in the
-- scrub, and the next ones are washed in the same tub. With the switch on it fails (a script error, which the gate
-- counts) when a cat does not face the camera within SETTLE seconds of the start of a step: the foam, the rinse, the
-- brush and the photo. With the switch off it fails when the cat after the given up one does face it after his scrub:
-- the bug is then not what this scene measures.
-- FaceFrontGlide: a lightly dirty cat sits down while the camera is still at the tub's other side, on its way into the
-- close-up. With the switch on he keeps facing the shot; off he turns for the camera and stays off the shot (the
-- Studio look saw 45 degrees). Nothing is drawn; the scene shows no window.
local h = ...

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local UIShim = h.UIShim
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local ScrubController = UIShim.require(CLIENT .. "Controllers.ScrubController")
local WashView = UIShim.require(CLIENT .. "Spa.WashView")
local LiveFlags = UIShim.require("ReplicatedStorage.Shared.LiveFlags")
local Remotes = UIShim.require("ReplicatedStorage.Shared.Remotes")

local FRAME = 1 / 20
local SETTLE = 0.85 -- seconds: the turn back takes half a one, and the foam turns him again after about one
local NEAR = 2 -- degrees
local STEP = 0.13 -- of his width the pointer moves in a frame, the same rub at every size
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
	"brushHold",
	"washSides",
	"foamTurn",
	"brushTurn",
	"mudSight",
	"turnClean",
	"turnSure",
	"lowDirt",
}

local function fail(what)
	error("faceFront: " .. what, 0)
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

-- A mouse button that goes down once and moves over the screen.
local function pointer()
	local button = {
		UserInputType = Enum.UserInputType.MouseButton1,
		KeyCode = Enum.KeyCode.Unknown,
		Position = Vector3.zero,
	}
	local mouse = {
		UserInputType = Enum.UserInputType.MouseMovement,
		KeyCode = Enum.KeyCode.Unknown,
		Position = Vector3.zero,
	}
	local self = {}
	function self.move(x, y)
		mouse.Position = Vector3.new(x, y, 0)
		UIShim.fire(UIS.InputChanged, mouse, false)
	end
	function self.down(x, y)
		self.move(x, y)
		button.Position = Vector3.new(x, y, 0)
		UIShim.fire(UIS.InputBegan, button, false)
	end
	function self.up()
		UIShim.fire(UIS.InputEnded, button, false)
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

-- A rub that never lifts: over the cat's box in rows, one move a frame. Each call is the next move.
local function rubber(hand)
	local row, along, way = 0.2, 0, 1
	return function()
		local x1, y1, x2, y2 = rect(catModel())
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
local catSpot = Vector3.zero
local front = Vector3.zAxis -- where the cat faced as he sat down: the camera
local function seat(kind, needs)
	catId += 1
	UIShim.fire(Remotes.event("CatReady").OnClientEvent, catId, kind, needs, {}, nil, 5, 1, false)
	advance(4)
	local cat = catModel()
	if cat == nil then
		fail(`no cat model for {kind} in the tub`)
	end
	frame(cat)
	front = cat:GetPivot().LookVector
	catSpot = cat:GetPivot().Position
	return cat
end

local function meter()
	local fill, step = ScrubController.meter()
	return step, fill or 0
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

-- Degrees between where he faces now and the camera.
local function off()
	local look = catModel():GetPivot().LookVector
	return math.deg(math.acos(math.clamp(look:Dot(front), -1, 1)))
end

local function at()
	return `{ScrubController.stage()}/{meter()}`
end

-- Whether he comes to face the camera within SETTLE seconds, with the rubbing going on. How far off he was at best.
local function settles(rub)
	local best = math.huge
	for _ = 1, math.ceil(SETTLE / FRAME) do
		best = math.min(best, off())
		rub()
		advance()
	end
	return best <= NEAR, best
end

-- Rubs with the press held until `done` says so.
local function rubUntil(rub, done, what)
	for _ = 1, math.floor(60 / FRAME) do
		if done() then
			return
		end
		rub()
		advance()
	end
	fail(`{what} never came (at {at()}, the bar {select(2, meter())})`)
end

local function start(kind, needs)
	local cat = seat(kind, needs)
	local hand = pointer()
	local x1, y1, x2, y2 = rect(cat)
	hand.down((x1 + x2) / 2, (y1 + y2) / 2)
	return hand, rubber(hand)
end

local function giveUp(hand)
	hand.up()
	UIShim.fire(Remotes.event("CatGaveUp").OnClientEvent, catId)
	advance(20) -- his last turn ends
end

-- A cat turned to show the mud on his back is given up there.
local function leaveTurned()
	local hand, rub = start("Tabby", { "smell" })
	rubUntil(rub, function()
		return off() > 60
	end, "the turn in the scrub")
	giveUp(hand)
end

local function step(name)
	return function()
		return (select(1, meter())) == name
	end
end

local function faces(rub, what)
	local ok, best = settles(rub)
	if not ok then
		fail(`{what}: he stood {math.floor(best)} degrees off the camera (at {at()})`)
	end
end

-- A cat with a little mud sits down while the camera is on its way in from the tub's other side. The gate has no wash
-- camera, so the close-up is stood in for: held from the start, its shot known after `RISE` frames. How far off the
-- shot he stands once the camera is there.
local RISE = 6
local function glideIn()
	seat("Biscuit", { "smell" })
	local camera = workspace.CurrentCamera
	local shot = camera.CFrame
	UIShim.fire(Remotes.event("CatGaveUp").OnClientEvent, catId)
	advance(20)
	local middle = catSpot
	camera.CFrame = CFrame.new(middle)
		* CFrame.Angles(0, math.pi / 2, 0)
		* CFrame.new(-middle)
		* shot
	local holds, shotOf = WashView.holds, WashView.shot
	local up = false
	WashView.holds = function()
		return true
	end
	WashView.shot = function()
		return if up then shot else nil
	end
	local ok, why = pcall(function()
		catId += 1
		UIShim.fire(
			Remotes.event("CatReady").OnClientEvent,
			catId,
			"Biscuit",
			{ "smell" },
			{},
			nil,
			5,
			1,
			false
		)
		advance(RISE)
		up = true
		advance(30)
		camera.CFrame = shot
		advance(60)
	end)
	WashView.holds, WashView.shot = holds, shotOf
	if not ok then
		error(why, 0)
	end
	return off()
end

local started = false
-- Runs `body` with the real controller and the gate's camera on him, and always puts both away. At one size: which
-- way he faces is the same at all of them.
local function staged(on, body)
	return function()
		h.flag("washView", false)
		if workspace.CurrentCamera.ViewportSize.X ~= 1280 or LiveFlags.isOn("washView") then
			return -- another size; or dev's switch state, whose wash camera the gate has no stand-in for
		end
		for _, flag in FLAGS do
			h.flag(flag, true)
		end
		h.flag("faceFront", on)
		UIShim.setProjecting(true)
		local realFrame = workspace.CurrentCamera.CFrame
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
			ok, why = pcall(body)
		end)
		h.flag("scrubPrototype", false)
		advance(4)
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
			"FaceFrontOn",
			staged(true, function()
				leaveTurned()
				local hand, rub = start("Tabby", { "smell" })
				rubUntil(rub, step("lather"), "the foam")
				faces(rub, "the foam, after a cat given up while turned")
				rubUntil(rub, step("rinse"), "the rinse")
				faces(rub, "the rinse, after the foam's turns")
				giveUp(hand)
				-- the kitten: scrub, brush, photo
				leaveTurned()
				hand, rub = start("Suds", {})
				rubUntil(rub, step("brush"), "the brush")
				faces(rub, "the brush")
				rubUntil(rub, function()
					return ScrubController.stage() == "styled"
				end, "the photo")
				hand.up()
				faces(function() end, "the photo")
				if off() > NEAR then
					fail(`the photo: he turned away again, {math.floor(off())} degrees`)
				end
			end),
		},
		{
			"FaceFrontOff",
			staged(false, function()
				leaveTurned()
				local hand, rub = start("Tabby", { "smell" })
				rubUntil(rub, step("lather"), "the foam")
				if settles(rub) then
					fail(
						"with the switch off he faced the camera: this scene no longer shows the bug"
					)
				end
				hand.up()
			end),
		},
		{
			"FaceFrontGlide",
			staged(true, function()
				local at = glideIn()
				if at > NEAR then
					fail(
						`he turned {math.floor(at)} degrees off the shot while the camera glided in`
					)
				end
			end),
		},
		{
			"FaceFrontGlideOff",
			staged(false, function()
				if glideIn() < 20 then
					fail(
						"with the switch off he kept to the shot: this scene no longer shows the bug"
					)
				end
			end),
		},
	},
}
