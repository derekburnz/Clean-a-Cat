--!nocheck
-- PerfumeBeat (issue 4730, switch perfumeBeat; Derek 2026-12-27: "instead of holding areas it makes you click in certain
-- circles that appear at the correct time like a mini rhythm game (and have it effect stars/bonus pay)").
--
-- PerfumeBeatPlayed: the real ScrubController washes an Epic cat up to the perfume and plays it, by mouse on the
-- computer, by controller on the laptop and by touch on a phone or tablet. It fails (a script error, which the gate
-- counts) when a tap on each circle as its ring closes is not told to the server as 5 Perfect, when the wash does not go
-- on to the bow after the last circle, or when a circle comes up off the cat.
-- PerfumeBeatHeld (computer): a press that is held all through hits nothing, and the step still ends by itself with
-- nothing to pay. PerfumeBeatHoldOff (computer): with the switch off the press and hold still does the step.
-- PerfumeQuickPlayed, PerfumeQuickOff, PerfumeQuickTip (switch perfumeQuick, issue 5193): the first circle is up as the
-- step starts, with the switch off it is not, and the pointer tip still shows a new player the tap.
-- PerfumeJetPlayed, PerfumeJetOff (switch perfumeJet, issue 5213): every tap shoots a jet at its circle.
-- PerfumeBeatCircles, PerfumeBeatHit, PerfumeBeatPad, PerfumeBeatStill: the circles over the real wash HUD on every
-- size. They fail when a circle is under 44 px, off the safe area, or over the task list, the wash bar or a button.
local h = ...

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local UIShim = h.UIShim
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local ScrubController = UIShim.require(CLIENT .. "Controllers.ScrubController")
local PerfumeBeat = UIShim.require(CLIENT .. "Spa.PerfumeBeat")
local BeatCircles = UIShim.require(CLIENT .. "UI.HUD.BeatCircles")
local WashPops = UIShim.require(CLIENT .. "Effects.WashPops")
local Rules = UIShim.require("ReplicatedStorage.Shared.PerfumeBeatRules")
local JetRules = UIShim.require("ReplicatedStorage.Shared.PerfumeJetRules")
local LiveFlags = UIShim.require("ReplicatedStorage.Shared.LiveFlags")
local Remotes = UIShim.require("ReplicatedStorage.Shared.Remotes")

local FRAME = 1 / 20
local KIND = "LilacCloud" -- an Epic cat, so his wash has the perfume
local MOUSE, TOUCH, PAD =
	Enum.UserInputType.MouseButton1, Enum.UserInputType.Touch, Enum.UserInputType.Gamepad1
local FLAGS = {
	"rareSteps",
	"sprayFirst",
	"stepsFinish",
	"washMeter",
	"washTrim",
	"washFinal",
	"brushHold",
	"scrubReach",
	"shakeQuick",
	"washTool",
	"toolOnCat",
	"toolRest",
}

local function fail(what)
	error("perfumeBeat: " .. what, 0)
end

local function advance(frames)
	UIShim.advance(FRAME * (frames or 1), FRAME)
end

-- The real wash ------------------------------------------------------------------------------------------------------

local function catModel()
	local folder = workspace:FindFirstChild("PH_SpaPrototype")
	for _, child in if folder then folder:GetChildren() else {} do
		if child:IsA("Model") and string.find(child.Name, "_Cat_") then
			return child
		end
	end
	return nil
end

local function look(cat)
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

-- A finger, a mouse button or a controller's trigger.
local function pointer(kind)
	local at = Vector3.new(0, 0, 0)
	local input = {
		UserInputType = kind,
		KeyCode = if kind == PAD then Enum.KeyCode.ButtonR2 else Enum.KeyCode.Unknown,
		Position = at,
	}
	local self = {}
	function self.move(x, y)
		at = Vector3.new(x, y, 0)
		if kind == TOUCH then
			input.Position = at
			UIShim.fire(UIS.InputChanged, input, false)
		elseif kind == MOUSE then
			UIShim.fire(UIS.InputChanged, {
				UserInputType = Enum.UserInputType.MouseMovement,
				KeyCode = Enum.KeyCode.Unknown,
				Position = at,
			}, false)
		end
	end
	function self.down(x, y)
		at = Vector3.new(x, y, 0)
		input.Position = if kind == PAD then Vector3.zero else at -- a controller's press has no place
		UIShim.fire(UIS.InputBegan, input, false)
	end
	function self.up()
		UIShim.fire(UIS.InputEnded, input, false)
	end
	function self.point()
		return if kind == PAD then Vector2.new(at.X, at.Y) else nil
	end
	return self
end

local catId = 0
-- Washes a cat with one held press up to the perfume.
local function toPerfume(kind)
	catId += 1
	UIShim.fire(Remotes.event("CatReady").OnClientEvent, catId, KIND, {}, {}, nil, 5, 1, false)
	advance(4)
	local cat = catModel()
	if cat == nil then
		fail(`no cat model for {KIND} in the tub`)
	end
	look(cat)
	local hand = pointer(kind)
	ScrubController.pad.point = hand.point
	local x1, y1, x2, y2 = rect(cat)
	hand.down((x1 + x2) / 2, (y1 + y2) / 2)
	local row, along, way = 0.2, 0.2, 1
	for _ = 1, math.floor(60 / FRAME) do
		-- the list already says Spray while he dries: the circles, or without them the bar, tell when the step begins
		if
			PerfumeBeat.running()
			or (
				ScrubController.stage() == "perfume"
				and select(2, ScrubController.meter()) == "perfume"
			)
		then
			return cat, hand
		end
		along += way * 0.13
		if along > 0.8 or along < 0.2 then
			along = math.clamp(along, 0.2, 0.8)
			way = -way
			row = if row > 0.8 then 0.2 else row + 0.1
		end
		hand.move(x1 + (x2 - x1) * along, y1 + (y2 - y1) * row)
		advance()
	end
	fail(`the perfume never came (stage {ScrubController.stage()})`)
end

local function onCat(cat, x, y)
	local ray = workspace.CurrentCamera:ScreenPointToRay(x, y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { cat }
	return workspace:Raycast(ray.Origin, ray.Direction * 200, params) ~= nil
end

-- What the server's NetService makes in the game. The controller hears these for good, so they are kept, but they stand
-- only while a scene here washes: a later scene's controllers would run on them (issue 4890).
local own, made = nil, {}
local function remotes()
	local folder = ReplicatedStorage:FindFirstChild(Remotes.FolderName)
	if folder == nil then
		own = own or Instance.new("Folder")
		folder = own
		folder.Name = Remotes.FolderName
		folder.Parent = ReplicatedStorage
	end
	for _, list in { Remotes.ClientToServer, Remotes.ServerToClient } do
		for _, name in list do
			if folder:FindFirstChild(name) == nil then
				local remote = made[name] or Instance.new("RemoteEvent")
				made[name] = remote
				remote.Name = name
				remote.Parent = folder
			end
		end
	end
end

local function away()
	for _, remote in made do
		remote.Parent = nil
	end
	if own then
		own.Parent = nil
	end
end

local started = false
-- Runs `body(sent)` with the real controller; `sent` fills with each ReportPerfume's two numbers.
local function staged(on, kinds, body)
	return function()
		local kind = kinds[workspace.CurrentCamera.ViewportSize.X]
		h.flag("washView", false)
		if kind == nil or LiveFlags.isOn("washView") then
			return -- another size; or dev's switch state, whose wash camera the gate has no stand-in for
		end
		for _, flag in FLAGS do
			h.flag(flag, true)
		end
		h.flag(Rules.FLAG, on)
		UIShim.setProjecting(true)
		local pad = ScrubController.pad
		local realPoint, realFrame = pad.point, workspace.CurrentCamera.CFrame
		local realType = workspace.CurrentCamera.CameraType
		remotes()
		if not started then
			started = true
			task.spawn(ScrubController.Start)
		end
		local sent = {}
		local real = Remotes.event
		rawset(Remotes, "event", function(name)
			local event = real(name)
			if name ~= "ReportPerfume" then
				return event
			end
			return {
				FireServer = function(_, _id, _seq, perfect, good)
					table.insert(sent, `{perfect} {good}`)
				end,
			}
		end)
		h.flag("scrubPrototype", true)
		advance(4)
		local ok, why = false, "the scene stopped part way, waiting for something"
		task.spawn(function()
			ok, why = pcall(body, kind, sent)
		end)
		h.flag("scrubPrototype", false)
		advance(4)
		rawset(Remotes, "event", real)
		away()
		pad.point = realPoint
		-- left Scriptable, the idle hand and the check-in's arrow took every later scene for a cutscene (issue 4890)
		workspace.CurrentCamera.CameraType = realType
		workspace.CurrentCamera.CFrame = realFrame
		UIShim.setProjecting(false)
		if ok and PerfumeBeat.running() then
			ok, why = false, "perfumeBeat: the circles went on after the wash was put away"
		end
		if not ok then
			error(why, 0)
		end
	end
end

-- Each hit's note, a little higher than the one before it.
local function notes(body)
	local Audio = UIShim.require(CLIENT .. "Audio")
	local real, pitches = Audio.play, {}
	rawset(Audio, "play", function(cue, options)
		if cue == PerfumeBeat.CUE then
			table.insert(pitches, if options then options.pitch else 1)
		end
		return real(cue, options)
	end)
	local ok, why = pcall(body)
	rawset(Audio, "play", real)
	if not ok then
		error(why, 0)
	end
	for index, pitch in pitches do
		if index > 1 and pitch <= pitches[index - 1] then
			fail(`note {index} is not higher than the one before it`)
		end
	end
	if #pitches ~= Rules.COUNT then
		fail(`{#pitches} notes for {Rules.COUNT} hits`)
	end
	if UIShim.require(CLIENT .. "Audio.Cues")[PerfumeBeat.CUE].ids[1] == nil then
		fail("the note has no sound file")
	end
end

local function played(kind, sent, watch)
	local cat, hand = toPerfume(kind)
	hand.up()
	if not PerfumeBeat.running() then
		fail("the step began with no circles")
	end
	local taps, tapAt, endAt = 0, 0, 0
	for frame = 1, math.floor(12 / FRAME) do
		advance()
		if watch then
			watch(frame)
		end
		if ScrubController.stage() ~= "perfume" then
			endAt = frame
			break
		end
		local point, left = PerfumeBeat.target()
		if point and left <= FRAME then
			local at = workspace.CurrentCamera:WorldToScreenPoint(point)
			if not onCat(cat, at.X, at.Y) then
				fail(`circle {taps + 1} is off the cat`)
			end
			hand.down(at.X, at.Y)
			hand.up()
			taps += 1
			tapAt = frame
		end
	end
	if ScrubController.stage() ~= "fluffed" then
		fail(`the wash did not go on to the bow ({ScrubController.stage()} after {taps} taps)`)
	end
	if table.concat(sent, ", ") ~= "5 0" then
		fail(`{taps} taps in time were told as "{table.concat(sent, ", ")}", not "5 0"`)
	end
	return (endAt - tapAt) * FRAME -- how long the full bar stayed
end

local function held(kind, sent)
	local cat, hand = toPerfume(kind) -- the press that brushed him is still down
	local x1, y1, x2, y2 = rect(cat)
	hand.up()
	hand.down((x1 + x2) / 2, (y1 + y2) / 2) -- before any circle is up
	for _ = 1, math.floor(12 / FRAME) do
		advance()
		if ScrubController.stage() ~= "perfume" then
			break
		end
		local point = PerfumeBeat.target()
		if point then
			local at = workspace.CurrentCamera:WorldToScreenPoint(point)
			hand.move(at.X, at.Y) -- even dragged onto each circle
		end
	end
	hand.up()
	if ScrubController.stage() ~= "fluffed" then
		fail(`with no tap the step did not end ({ScrubController.stage()})`)
	end
	if table.concat(sent, ", ") ~= "0 0" then
		fail(`a held press was told as "{table.concat(sent, ", ")}", not "0 0"`)
	end
end

local function holdOff(kind, sent)
	local cat, hand = toPerfume(kind)
	if PerfumeBeat.running() then
		fail("circles with the switch off")
	end
	local x1, y1, x2, y2 = rect(cat)
	hand.up()
	advance(4)
	hand.down((x1 + x2) / 2, (y1 + y2) / 2)
	for turn = 1, math.floor(8 / FRAME) do
		hand.move((x1 + x2) / 2 + turn % 2 * 4, (y1 + y2) / 2)
		advance()
		if ScrubController.stage() ~= "perfume" then
			break
		end
	end
	hand.up()
	if ScrubController.stage() ~= "fluffed" or #sent > 0 then
		fail(`with the switch off the hold did not finish the step ({ScrubController.stage()})`)
	end
end

-- (perfumeQuick, issue 5193) The first circle is up as the step starts, or with the switch off not for a while yet, and
-- no word lies on it; the bow comes soon after the last tap; the five taps count in full either way.
local function quick(on)
	return function(kind, sent)
		h.flag(Rules.QUICK_FLAG, on)
		-- a player who has played it: the longer first lead is the pointer tip's
		local me = Players.LocalPlayer
		local met = me:GetAttribute("MetSteps")
		me:SetAttribute("MetSteps", Rules.STEP_ID)
		-- the brush's word is still up as the circles begin, as it is for a cat who needs no dry
		local realStart = PerfumeBeat.start
		rawset(PerfumeBeat, "start", function(cat, ...)
			WashPops.cheer("So fluffy!", cat:GetBoundingBox().Position, "done")
			return realStart(cat, ...)
		end)
		local upAt, wordAt = nil, 0
		local ok, stayed = pcall(played, kind, sent, function(frame)
			if upAt == nil and PerfumeBeat.target() then
				upAt = frame
			end
			local pops = me.PlayerGui:FindFirstChild("CleanACat_Fx_WashPops")
			for _, pop in if pops then pops:GetChildren() else {} do
				if pop.Name == "Pop" and pop.Text == "So fluffy!" then
					wordAt = frame * FRAME
				end
			end
		end)
		rawset(PerfumeBeat, "start", realStart)
		me:SetAttribute("MetSteps", met)
		h.flag(Rules.QUICK_FLAG, false)
		if not ok then
			error(stayed, 0)
		end
		if on and stayed > 0.4 + 1e-6 then
			fail(`the full bar stayed {stayed} s after the last tap`)
		elseif not on and stayed < 0.5 then
			fail(`with perfumeQuick off the full bar stayed only {stayed} s`)
		end
		local seconds = (upAt or 999) * FRAME
		if on and seconds > 0.1 + 1e-6 then
			fail(`the first circle came up {seconds} s into the step`)
		elseif not on and seconds < 0.7 then
			fail(`with perfumeQuick off the first circle came up at {seconds} s already`)
		end
		if on and wordAt > 0.3 then
			fail(`"So fluffy!" lay over the circles until {wordAt} s`)
		elseif not on and wordAt < 0.5 then
			fail(`"So fluffy!" was gone at {wordAt} s with perfumeQuick off`)
		end
	end
end

-- (perfumeJet, issue 5213) Each tap shoots one jet from the bottle to the circle that was tapped, and none with the
-- switch off. The five taps still count in full.
local function jets(on)
	return function(kind, sent)
		h.flag(JetRules.FLAG, on)
		local PerfumeJet = UIShim.require(CLIENT .. "Effects.PerfumeJet")
		local Effects = UIShim.require(CLIENT .. "Effects")
		local shots, bursts, wanted = {}, 0, {}
		local realFire, realBurst, realPress = PerfumeJet.fire, Effects.burstFrom, PerfumeBeat.press
		rawset(PerfumeJet, "fire", function(from, to)
			table.insert(shots, { from = from, to = to })
			return realFire(from, to)
		end)
		rawset(Effects, "burstFrom", function(name, frame, speed, slowest)
			if name == PerfumeJet.PRESET then
				bursts += 1
				local shot = shots[#shots]
				local way = shot.to - shot.from
				if frame.UpVector:Dot(way.Unit) < 0.99 then
					fail("a jet does not blow at its circle")
				end
				if math.abs(speed * JetRules.reach(JetRules.FLIGHT) - way.Magnitude) > 0.05 then
					fail(
						`a jet of {speed} studs a second does not end at its circle, {way.Magnitude} off`
					)
				end
			end
			return realBurst(name, frame, speed, slowest)
		end)
		rawset(PerfumeBeat, "press", function(at)
			table.insert(wanted, (PerfumeBeat.target()))
			return realPress(at)
		end)
		local ok, why = pcall(played, kind, sent)
		rawset(PerfumeJet, "fire", realFire)
		rawset(Effects, "burstFrom", realBurst)
		rawset(PerfumeBeat, "press", realPress)
		h.flag(JetRules.FLAG, false)
		if not ok then
			error(why, 0)
		end
		local want = if on then Rules.COUNT else 0
		if #shots ~= want or bursts ~= want then
			fail(`{#shots} jets and {bursts} bursts for {#wanted} taps, not {want}`)
		end
		for index, shot in shots do
			if (shot.to - wanted[index]).Magnitude > 0.05 then
				fail(`jet {index} went to another circle than the one tapped`)
			end
		end
	end
end

-- The circles over the HUD -------------------------------------------------------------------------------------------

local stand: Model? = nil
local function standIn()
	local cat = Instance.new("Model")
	cat.Name = "PH_PerfumeBeatCat"
	for _, piece in { { Vector3.new(3, 2.6, 2.4), 0 }, { Vector3.new(2.2, 1.8, 1.8), 2 } } do
		local part = Instance.new("Part")
		part.Size = piece[1]
		part.CFrame = CFrame.new(0, 100 + piece[2], 0)
		part.Anchored = true
		part.Parent = cat
	end
	cat.Parent = workspace
	stand = cat
	return cat
end

-- Runs the circles to `at` seconds with a tap in time on the first `hits` of them, and leaves them up.
local function drawn(at, hits, pad, still)
	return function()
		h.hud(true)
		for _, key in
			{
				"washChecklist",
				"noStepCount",
				"autoTool",
				"kidWords",
				"stepLineRow",
				"phoneList",
				"oneList",
				"rareSteps",
			}
		do
			h.flag(key, true)
		end
		h.flag(Rules.FLAG, true)
		h.UI.setCoins(1240)
		h.UI.setWashStage("perfume")
		h.UI.setWashPlan({ "bath", "claws", "brushLast", "perfume", "sprayFirst" })
		h.UI.setWashMeter(hits / Rules.COUNT, "perfume")
		UIShim.advance(0.5)
		local Comfort = UIShim.require(CLIENT .. "UI.Comfort")
		local realInput, realStill = Comfort.input, Comfort.reducedMotion
		local camera = workspace.CurrentCamera
		local realFrame = camera.CFrame
		if stand then
			stand:Destroy()
		end
		local cat = standIn()
		UIShim.setProjecting(true)
		camera.FieldOfView = 50
		camera.CFrame = CFrame.lookAt(Vector3.new(0, 102, -7.5), Vector3.new(0, 101, 0))
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { cat }
		local ok, why = pcall(function()
			rawset(Comfort, "input", function()
				return if pad then Enum.PreferredInput.Gamepad else realInput()
			end)
			rawset(Comfort, "reducedMotion", function()
				return still == true
			end)
			PerfumeBeat.start(cat, params, function() end, function() end)
			local clock, done = 0, 0
			while clock < at do
				PerfumeBeat.tick(FRAME, false)
				clock += FRAME
				local _, left = PerfumeBeat.target()
				if done < hits and left ~= 0 and left <= FRAME then
					PerfumeBeat.press(nil)
					done += 1
				end
			end
			local layer = Players.LocalPlayer.PlayerGui:FindFirstChild(BeatCircles.NAME)
			local min, max = BeatCircles.area()
			local zones = BeatCircles.zones()
			if #zones == 0 then
				fail("no part of the HUD is known to the circles")
			end
			local up = 0
			for _, circle in layer.Full:GetChildren() do
				up += 1
				local size = circle.AbsoluteSize
				if size.X < 44 then
					fail(`{circle.Name} is {size.X} px`)
				end
				local middle = circle.AbsolutePosition + size / 2
				if not Rules.clear(middle, size.X - 2, min, max, zones) then
					fail(
						`{circle.Name} at {middle.X}, {middle.Y} is off the clear area or over the HUD`
					)
				end
			end
			if up == 0 then
				fail(`no circle is up at {at} s`)
			end
		end)
		rawset(Comfort, "input", realInput)
		rawset(Comfort, "reducedMotion", realStill)
		UIShim.setProjecting(false)
		camera.CFrame = realFrame
		if not ok then
			error(why, 0)
		end
	end
end

-- The pointer tip taps the circle that is next, on it, with the words, and is gone once it is known and hit in time.
local function tip(soon)
	if game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_calmTips") then
		return -- dev's switch state: calmTips (issue 5341) replaced this, scene CalmTips; the other sizes check it
	end
	h.flag(Rules.QUICK_FLAG, soon == true)
	for _, key in
		{
			"everyTip",
			"washShowHow",
			"stepHint",
			"hintOnCat",
			"showHand",
			"fingerHint",
			"kidWords",
			"rareSteps",
			Rules.FLAG,
		}
	do
		h.flag(key, true)
	end
	if stand then
		stand:Destroy()
	end
	local cat = standIn()
	UIShim.setProjecting(true)
	local camera = workspace.CurrentCamera
	camera.FieldOfView = 50
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 102, -7.5), Vector3.new(0, 101, 0))
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { cat }
	PerfumeBeat.start(cat, params, function() end, function() end)
	h.UI.setWashStage("perfume")
	h.UI.setWashMeter(0, "perfume")
	local seen, clock = 0, 0
	while clock < 5 and seen < 6 do
		PerfumeBeat.tick(FRAME, false)
		UIShim.advance(FRAME, FRAME)
		clock += FRAME
		local layer = Players.LocalPlayer.PlayerGui:FindFirstChild("ShowHow")
		local finger = if layer then layer:FindFirstChild("Finger") else nil
		local point, left = PerfumeBeat.target()
		if finger and finger.Visible and point and math.abs(left) < Rules.PERFECT then
			seen += 1
			local at = camera:WorldToScreenPoint(point)
			local off = (Vector2.new(at.X, at.Y) - finger.AbsolutePosition).Magnitude
			if off > BeatCircles.side() / 2 then
				fail(`the pointer tip is {off} px from the circle it shows`)
			end
		end
	end
	if seen == 0 then
		fail("the pointer tip never tapped a circle")
	end
end

return {
	close = function()
		PerfumeBeat.stop()
		if stand then
			stand:Destroy() -- left in the world, the wash of a later scene met it as another player
			stand = nil
		end
		UIShim.setProjecting(false)
		h.flag(Rules.QUICK_FLAG, false)
		h.UI.setWashMeter(nil, nil)
		h.UI.setWashStage(nil)
		workspace.CurrentCamera.CFrame = CFrame.new(0, 10, 0)
		workspace.CurrentCamera.FieldOfView = 70
	end,
	scenes = {
		{ "PerfumeBeatTip", tip },
		{
			"PerfumeQuickTip",
			function()
				tip(true)
			end,
		},
		{ "PerfumeQuickPlayed", staged(true, { [1280] = MOUSE, [844] = TOUCH }, quick(true)) },
		{ "PerfumeQuickOff", staged(true, { [1280] = MOUSE }, quick(false)) },
		{
			"PerfumeBeatPlayed",
			staged(true, {
				[1280] = MOUSE,
				[1366] = PAD,
				[844] = TOUCH,
				[667] = TOUCH,
				[1180] = TOUCH,
			}, function(kind, sent)
				notes(function()
					played(kind, sent)
				end)
			end),
		},
		{
			"PerfumeJetPlayed",
			staged(true, { [1280] = MOUSE, [1366] = PAD, [844] = TOUCH }, jets(true)),
		},
		{ "PerfumeJetOff", staged(true, { [1280] = MOUSE }, jets(false)) },
		{ "PerfumeBeatHeld", staged(true, { [1280] = MOUSE }, held) },
		{ "PerfumeBeatHoldOff", staged(false, { [1280] = MOUSE }, holdOff) },
		{ "PerfumeBeatCircles", drawn(2.9, 0) },
		{ "PerfumeBeatHit", drawn(3.1, 2) },
		{ "PerfumeBeatPad", drawn(2.85, 1, true) },
		{ "PerfumeBeatStill", drawn(2.85, 1, false, true) },
	},
}
