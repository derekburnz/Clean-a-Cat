--!nocheck
-- PadBow (issue 5113, switch padBow): the bow step on a controller, by the real ScrubController with a real cat model.
--   PadBowOn   the wash hand goes to the bow by itself under a guide with A and "Press"; the stick can still take it
--              away and it stays there; one press of A away from the bow picks the one bow
--   PadBowOff  the fault: the hand stays on the cat under "Hold", and A there does nothing
--   PadBowHint the show-how hint at that step says "Press the bow", not to move it onto the cat
-- Each fails (a script error, which the gate counts) on a miss.
local h = ...

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local UIShim = h.UIShim
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local ScrubController = UIShim.require(CLIENT .. "Controllers.ScrubController")
local PadCursor = UIShim.require(CLIENT .. "Spa.PadCursor")
local WashView = UIShim.require(CLIENT .. "Spa.WashView")
local LiveFlags = UIShim.require("ReplicatedStorage.Shared.LiveFlags")
local Remotes = UIShim.require("ReplicatedStorage.Shared.Remotes")

local FRAME = 1 / 20
local FLAGS = {
	"washMeter",
	"washTrim",
	"washFinal",
	"barsNeverStick",
	"brushParts",
	"brushHold",
	"stepsFinish",
	"scrubReach",
	"shakeQuick",
	"bowDrag",
	"bowGuide",
	"padWash",
	"padGaps",
}
local PAD = Enum.UserInputType.Gamepad1
local started = false
local catId = 5113000

local function fail(what)
	error("padBow: " .. what, 0)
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

local function catModel()
	local folder = workspace:FindFirstChild("PH_SpaPrototype")
	for _, child in if folder then folder:GetChildren() else {} do
		if child:IsA("Model") and string.find(child.Name, "_Cat_") then
			return child
		end
	end
	return nil
end

local function press()
	local input = { UserInputType = PAD, KeyCode = Enum.KeyCode.ButtonA, Position = Vector3.zero }
	UIShim.fire(UIS.InputBegan, input, false)
	advance(0.1)
	UIShim.fire(UIS.InputEnded, input, false)
	advance(0.1)
end

local function stick(x, y)
	UIShim.fire(
		UIS.InputChanged,
		{ UserInputType = PAD, KeyCode = Enum.KeyCode.Thumbstick1, Position = Vector3.new(x, y, 0) },
		false
	)
end

-- How far the hand is from the bow on the screen, px.
local function apart()
	local bow = ScrubController.nextBow()
	local hand = PadCursor.point()
	if bow == nil or hand == nil then
		fail(`no {if bow then "wash hand" else "bow"} at the bow step`)
	end
	local at = workspace.CurrentCamera:WorldToScreenPoint(bow)
	return (Vector2.new(at.X, at.Y) - hand).Magnitude
end

local function guide()
	local gui = game:GetService("Players").LocalPlayer.PlayerGui
		:FindFirstChild("CleanACat_PadCursor")
	return gui.Guide
end

local function bowStep()
	catId += 1
	UIShim.fire(Remotes.event("CatReady").OnClientEvent, catId, "Tabby", {}, {}, nil, 5, 1, false)
	advance(0.2)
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
	advance(0.3) -- the hand shows on the cat
	-- scrubbed and brushed with A held, by a hand the scene moves over him; then the stick's own hand again
	local real, at = PadCursor.point, Vector2.zero
	PadCursor.point = function()
		return at
	end
	local middle = camera:WorldToScreenPoint(box.Position)
	local edge = camera:WorldToScreenPoint(box.Position + camera.CFrame.UpVector * size.Y / 2)
	local reach = math.abs(edge.Y - middle.Y)
	local input = { UserInputType = PAD, KeyCode = Enum.KeyCode.ButtonA, Position = Vector3.zero }
	local turn = 0
	while ScrubController.stage() ~= "fluffed" and turn < 1200 do
		if turn % 100 == 0 then
			UIShim.fire(UIS.InputEnded, input, false)
			UIShim.fire(UIS.InputBegan, input, false)
		end
		turn += 1
		at = Vector2.new(
			middle.X + reach * 0.8 * math.sin(turn * 0.9),
			middle.Y + reach * 0.9 * math.sin(turn * 0.05)
		)
		advance(FRAME)
	end
	UIShim.fire(UIS.InputEnded, input, false)
	PadCursor.point = real
	advance(1.5)
	if ScrubController.stage() ~= "fluffed" then
		fail(
			`the bow step never came (stage {ScrubController.stage()}, bar {ScrubController.meter()})`
		)
	end
end

-- `wash`: the body washes a cat with the real controller.
local function staged(on, wash, body)
	return function()
		h.hud(true)
		h.flag("washView", false)
		if wash and LiveFlags.isOn("washView") then
			return -- dev's switch state, whose wash camera the gate has no stand-in for (as BrushHold)
		end
		for _, flag in FLAGS do
			h.flag(flag, true)
		end
		h.flag("padBow", on)
		UIShim.setProjecting(true)
		UIS.PreferredInput = Enum.PreferredInput.Gamepad
		UIShim.setLastInput(PAD)
		local realActive, realFrame = WashView.active, workspace.CurrentCamera.CFrame
		WashView.active = function()
			return true -- no wash camera here: the scene's own is on the cat
		end
		if wash and not started then
			started = true
			remotes()
			task.spawn(ScrubController.Start)
		end
		h.flag("scrubPrototype", wash)
		advance(0.2)
		local ok, why = false, "the scene stopped part way, waiting for something"
		task.spawn(function()
			ok, why = pcall(body)
		end)
		stick(0, 0)
		h.flag("scrubPrototype", false)
		advance(0.2)
		PadCursor.tick(FRAME, false, nil)
		WashView.active = realActive
		workspace.CurrentCamera.CFrame = realFrame
		UIShim.setProjecting(false)
		h.flag("padBow", false)
		UIS.PreferredInput = if UIS.TouchEnabled
			then Enum.PreferredInput.Touch
			else Enum.PreferredInput.KeyboardAndMouse
		UIShim.setLastInput(nil)
		if not ok then
			error(why, 0)
		end
	end
end

return {
	scenes = {
		{
			"PadBowOn",
			staged(true, true, function()
				bowStep()
				if apart() > PadCursor.RING / 2 then
					fail(`the hand is {apart()} px from the bow, not on it`)
				end
				if not guide().KeyPress.Visible or guide().KeyHold.Visible then
					fail("the guide does not show A for the bow")
				end
				stick(1, 0)
				advance(0.4)
				stick(0, 0)
				local away = apart()
				advance(1)
				if away < PadCursor.RING or math.abs(apart() - away) > PadCursor.RING / 2 then
					fail(
						`the stick took the hand {away} px off, and it is {apart()} px off a second later`
					)
				end
				press()
				if ScrubController.stage() == "fluffed" then
					fail("A away from the bow did not pick the one bow")
				end
			end),
		},
		{
			"PadBowOff",
			staged(false, true, function()
				bowStep()
				if apart() < PadCursor.RING then
					fail("with the switch off the hand is on the bow: the scene measures nothing")
				end
				if not guide().KeyHold.Visible then
					fail("with the switch off the guide changed")
				end
				press()
				if ScrubController.stage() ~= "fluffed" then
					fail("with the switch off A on the cat picked the bow: no rollback")
				end
			end),
		},
		{
			"PadBowHint",
			staged(true, false, function()
				for _, flag in { "washShowHow", "stepHint", "showHand", "deviceWords" } do
					h.flag(flag, true)
				end
				local camera = workspace.CurrentCamera
				camera.CFrame = CFrame.lookAt(Vector3.new(0, 4, -12), Vector3.new(0, 3, 0))
				h.UI.setBowSource(function()
					return Vector3.new(2, 2.5, 0), Vector3.new(0, 4, 0)
				end)
				h.UI.setWashStage("dirty")
				h.UI.setWashStage("fluffed")
				PadCursor.tick(FRAME, true, camera.ViewportSize / 2, "bowPress")
				local realActive = PadCursor.active
				PadCursor.active = function()
					return true -- the controller has no cat here, so its next frame puts the hand away
				end
				local said = nil
				-- calmTips (issue 5341), on in dev's switch state, holds the finger back for 5 seconds
				local calm = LiveFlags.isOn("calmTips")
				for _ = 1, if calm then math.ceil(5.5 / FRAME) else 100 do
					advance(FRAME)
					local layer = game:GetService("Players").LocalPlayer.PlayerGui
						:FindFirstChild("ShowHow")
					for _, item in if layer then layer:GetDescendants() else {} do
						if item:IsA("TextLabel") and string.find(item.Text, "bow") then
							said = item.Text
						end
					end
				end
				PadCursor.active = realActive
				h.UI.setWashStage(nil)
				h.UI.setBowSource(function()
					return nil, nil
				end)
				if said ~= "Press the bow" then
					fail(`the hint says "{said}"`)
				end
			end),
		},
	},
}
