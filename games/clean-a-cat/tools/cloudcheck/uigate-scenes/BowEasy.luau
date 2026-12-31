--!nocheck
-- BowEasy (issue 5397, switch bowEasy): the bow step and the photo by the real ScrubController with a real cat model,
-- a mouse and calmTips on (no yellow mark). In the first 2 seconds, with nothing touched:
--   BowEasyOn   the see-through bow shows on his head, the bow on its stand hops and the photo camera hops, with
--               nothing yellow and no finger; a tap on the bow puts it on; a tap on the cat takes the photo, but not in
--               the first second
--   BowEasyCat  a tap on the cat puts the bow on, but not in the first second; a drag let go off him does not
--   BowEasyOff  the fault: nothing shows where the bow goes, nothing moves, and none of those taps does anything
--   GiveUpPhoto (issue 5400, switch giveUpPhoto)  the Give up button shows at the bow, is away as the camera comes and
--               while the photo develops, and is back after 10 seconds with no photo; with the switch off it stays
-- Each fails (a script error, which the gate counts) on a miss.
local h = ...

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local UIShim = h.UIShim
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local ScrubController = UIShim.require(CLIENT .. "Controllers.ScrubController")
local BowDrag = UIShim.require(CLIENT .. "Spa.BowDrag")
local WashView = UIShim.require(CLIENT .. "Spa.WashView")
local LiveFlags = UIShim.require("ReplicatedStorage.Shared.LiveFlags")
local Remotes = UIShim.require("ReplicatedStorage.Shared.Remotes")

local FRAME = 1 / 20
local FLAGS = {
	"washMeter", "washTrim", "washFinal", "barsNeverStick", "brushParts", "brushHold", "stepsFinish", "scrubReach",
	"shakeQuick", "bowDrag", "bowGuide", "bowTable", "bowTableSeen", "calmTips", "photoCamera", "photoTap",
	"washNoWait",
}
local started = false
local catId = 5397000

local function fail(what)
	error("bowEasy: " .. what, 0)
end

local function advance(seconds)
	UIShim.advance(seconds, FRAME)
end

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

local function spaFolder()
	return workspace:FindFirstChild("PH_SpaPrototype")
end

local function catModel()
	local folder = spaFolder()
	for _, child in if folder then folder:GetChildren() else {} do
		if child:IsA("Model") and string.find(child.Name, "_Cat_") then
			return child
		end
	end
	return nil
end

local press = { UserInputType = Enum.UserInputType.MouseButton1, KeyCode = Enum.KeyCode.Unknown, Position = Vector3.zero }
local mouse = { UserInputType = Enum.UserInputType.MouseMovement, KeyCode = Enum.KeyCode.Unknown, Position = Vector3.zero }

local function move(at)
	mouse.Position = Vector3.new(at.X, at.Y, 0)
	UIShim.fire(UIS.InputChanged, mouse, false)
end

local function down(at)
	move(at)
	press.Position = Vector3.new(at.X, at.Y, 0)
	UIShim.fire(UIS.InputBegan, press, false)
end

local function up()
	UIShim.fire(UIS.InputEnded, press, false)
end

local function tap(at)
	down(at)
	advance(0.1)
	up()
	advance(0.1)
end

local function onScreen(world)
	local at = workspace.CurrentCamera:WorldToScreenPoint(world)
	return Vector2.new(at.X, at.Y)
end

local function catAt()
	return onScreen((catModel():GetBoundingBox()).Position)
end

-- Washes a new cat to the bow step, and returns as the bow shows.
local function bowStep()
	catId += 1
	UIShim.fire(Remotes.event("CatReady").OnClientEvent, catId, "Tabby", {}, {}, nil, 5, 1, false)
	advance(0.3)
	local cat = catModel()
	if cat == nil then
		fail("no cat in the tub")
	end
	local box, size = cat:GetBoundingBox()
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 50
	camera.CFrame = CFrame.lookAt(
		box.Position + cat:GetPivot().LookVector * (size.Magnitude * 2.5 + 4) + Vector3.new(0, 1, 0),
		box.Position
	)
	local middle = onScreen(box.Position)
	local reach = math.abs(onScreen(box.Position + camera.CFrame.UpVector * size.Y / 2).Y - middle.Y)
	local turn = 0
	while ScrubController.stage() ~= "fluffed" and turn < 1200 do
		local at = Vector2.new(
			middle.X + reach * 0.8 * math.sin(turn * 0.9),
			middle.Y + reach * 0.9 * math.sin(turn * 0.05)
		)
		if turn % 100 == 0 then
			up()
			down(at)
		end
		turn += 1
		move(at)
		advance(FRAME)
	end
	up()
	local waited = 0
	while ScrubController.waitingBow() == nil and waited < 5 do
		advance(FRAME)
		waited += FRAME
	end
	if ScrubController.waitingBow() == nil then
		fail(`no bow came (stage {ScrubController.stage()}, bar {ScrubController.meter()})`)
	end
end

local function ghostSeen()
	local ghost = catModel():FindFirstChild("BowGhost", true)
	for _, piece in if ghost then ghost:GetDescendants() else {} do
		if piece:IsA("BasePart") and piece.Transparency < 0.6 then
			return true
		end
	end
	return false
end

local function yellow()
	for _, piece in spaFolder():GetDescendants() do
		if piece:IsA("Highlight") and piece.Enabled then
			return piece:GetFullName()
		elseif piece:IsA("BillboardGui") and piece.Enabled then
			return piece:GetFullName()
		end
	end
	return nil
end

-- How far `model` goes up and down in `seconds`, studs; nothing yellow and no finger may show in them.
local function hops(model, seconds)
	local low, high = math.huge, -math.huge
	for _ = 1, math.floor(seconds / FRAME) do
		advance(FRAME)
		local y = model:GetPivot().Position.Y
		low, high = math.min(low, y), math.max(high, y)
		local mark = yellow()
		if mark then
			fail(`{mark} shows with calmTips on`)
		end
	end
	return high - low
end

local function look()
	return ScrubController.waitingBow():FindFirstChild(BowDrag.LOOK_NAME)
end

local function photoCamera()
	local model = spaFolder():FindFirstChild("PhotoCamera", true)
	for _, child in spaFolder():GetDescendants() do
		if model == nil and child:IsA("Model") and string.find(child.Name, "Camera") then
			model = child
		end
	end
	if model == nil then
		fail("no photo camera stands by the tub")
	end
	return model
end

local function cameraUp()
	for _, child in spaFolder():GetDescendants() do
		if child:IsA("Model") and string.find(child.Name, "Camera") then
			return true
		end
	end
	return false
end

local function staged(on, body)
	return function()
		h.hud(true)
		h.flag("washView", false)
		if LiveFlags.isOn("washView") or (not on and LiveFlags.isOn("bowEasy")) then
			return -- dev's switch state, whose wash camera the gate has no stand-in for (as BrushHold)
		end
		for _, flag in FLAGS do
			h.flag(flag, true)
		end
		h.flag("bowEasy", on)
		UIShim.setProjecting(true)
		local realActive, realFrame = WashView.active, workspace.CurrentCamera.CFrame
		WashView.active = function()
			return true -- no wash camera here: the scene's own is on the cat
		end
		if not started then
			started = true
			remotes()
			task.spawn(ScrubController.Start)
		end
		h.flag("scrubPrototype", true)
		advance(0.2)
		local ok, why = false, "the scene stopped part way, waiting for something"
		task.spawn(function()
			ok, why = pcall(body)
		end)
		h.flag("scrubPrototype", false)
		advance(0.2)
		WashView.active = realActive
		workspace.CurrentCamera.CFrame = realFrame
		UIShim.setProjecting(false)
		h.flag("bowEasy", false)
		if not ok then
			error(why, 0)
		end
	end
end

return {
	scenes = {
		{
			"BowEasyOn",
			staged(true, function()
				bowStep()
				if hops(look(), 2) < 0.15 then
					fail("the bow on its stand does not hop")
				end
				if not ghostSeen() then
					fail("nothing on his head shows where the bow goes")
				end
				tap(onScreen(ScrubController.waitingBow().Position))
				if ScrubController.stage() ~= "styled" then
					fail("a tap on the bow did not put it on")
				end
				tap(catAt())
				if not cameraUp() then
					fail("a tap on the cat in the first second took the photo")
				end
				if hops(photoCamera(), 2) < 0.25 then
					fail("the photo camera does not hop")
				end
				tap(catAt())
				if cameraUp() then
					fail("a tap on the cat did not take the photo")
				end
			end),
		},
		{
			"BowEasyCat",
			staged(true, function()
				bowStep()
				tap(catAt())
				if ScrubController.stage() ~= "fluffed" then
					fail("a tap on the cat as the bow showed put it on")
				end
				advance(1)
				local bow = ScrubController.waitingBow()
				local home = bow.Position
				down(onScreen(home))
				for i = 1, 6 do
					move(onScreen(home) + Vector2.new(0, i * 20)) -- away from him
					advance(FRAME)
				end
				up()
				advance(0.1)
				if ScrubController.stage() ~= "fluffed" or (bow.Position - home).Magnitude > 0.01 then
					fail("a drag let go off the cat did not bring the bow home")
				end
				tap(catAt())
				if ScrubController.stage() ~= "styled" then
					fail("a tap on the cat did not put the bow on")
				end
			end),
		},
		{
			"GiveUpPhoto",
			staged(true, function()
				local player = game:GetService("Players").LocalPlayer
				local done = player:GetAttribute("TutorialDone")
				player:SetAttribute("TutorialDone", true)
				h.flag("giveUp", true)
				local shows = false
				local link = ScrubController.giveUpChanged:Connect(function(on)
					shows = on
				end)
				local ok, why = pcall(function()
					for _, on in { false, true } do
						ReplicatedStorage:SetAttribute("LiveFlag_giveUpPhoto", on)
						bowStep()
						if not shows then
							fail("no Give up button at the bow")
						end
						tap(onScreen(ScrubController.waitingBow().Position))
						advance(2)
						if shows == on then
							fail(`Give up {if on then "covers" else "left"} the photo camera, switch {on}`)
						end
						if on then
							advance(9)
							if not shows then
								fail("Give up did not come back for a player who is stuck")
							end
						end
					end
					bowStep()
					tap(onScreen(ScrubController.waitingBow().Position))
					advance(2)
					tap(catAt())
					advance(1)
					if shows then
						fail("Give up came back while the photo develops")
					end
				end)
				link:Disconnect()
				ReplicatedStorage:SetAttribute("LiveFlag_giveUpPhoto", false)
				player:SetAttribute("TutorialDone", done)
				if not ok then
					error(why, 0)
				end
			end),
		},
		{
			"BowEasyOff",
			staged(false, function()
				bowStep()
				if hops(look(), 2) > 0 or ghostSeen() then
					fail("with the switch off something still shows: no rollback")
				end
				tap(onScreen(ScrubController.waitingBow().Position))
				tap(catAt())
				if ScrubController.stage() ~= "fluffed" then
					fail("with the switch off a tap put the bow on: no rollback")
				end
			end),
		},
	},
}
