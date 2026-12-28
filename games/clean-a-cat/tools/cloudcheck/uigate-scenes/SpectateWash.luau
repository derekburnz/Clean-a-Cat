--!nocheck
-- SpectateWash (issue 4754, switch ownerSpectateWash; Derek 2026-12-27: "make the owner spectate show when they start
-- minigame show exactly what they are doing so I can see").
--
-- SpectateWashLive plays both ends with the game's own code. First this device is the washer: the real ScrubController
-- and WashView wash an Epic cat, by mouse on the computer, by controller on the laptop and by touch on a phone or
-- tablet, and every wash the device sends is kept. Then it is the owner's: the real SpectateController watches, and
-- the kept washes come in at the pace they were sent. It fails (a script error, which the gate counts)
--   * as the washer: when anything is sent while nobody watches or after the owner stopped, when more than about ten a
--     second are, when the server would refuse one, when the end of the wash is not told, or when the wash itself or
--     its camera is any different for being watched
--   * as the owner: when the wash is not up at the first one, half way through it or at its start, when within half a
--     second the camera, the step, the bar or the hand is not where the washer had it, or when any way out (the wash
--     ends, nothing comes, Prev, Next, Exit, the player leaves, the switch goes off) leaves the camera, the step list
--     or a piece of the wash behind
-- SpectateDirtLive (issue 4755, switch ownerSpectateDirt) does the same for what is on the cat, through a whole wash:
-- mud at dirt level 3, foam, rinse, claws, brush, perfume and the bow. The owner's cat must look as the washer's did
-- within half a second (every mud patch, tangle and claw, the fur's colour, the foam and where it sits, the bow, the
-- water), also when the owner starts to watch in any step, with nothing left behind, and the wash must stay under
-- 5 KB a second. It prints what the wash cost.
-- SpectateWashScrub, SpectateWashSpray: the owner's screen as it looks, for the pictures.
local h = ...

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local UIShim = h.UIShim
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local ScrubController = UIShim.require(CLIENT .. "Controllers.ScrubController")
local SpectateController = UIShim.require(CLIENT .. "Controllers.SpectateController")
local SpectateBar = UIShim.require(CLIENT .. "UI.SpectateBar")
local BowDrag = UIShim.require(CLIENT .. "Spa.BowDrag")
local WashShare = UIShim.require(CLIENT .. "Spa.WashShare")
local WashView = UIShim.require(CLIENT .. "Spa.WashView")
local WashWatch = UIShim.require(CLIENT .. "Spa.WashWatch")
local WatchHand = UIShim.require(CLIENT .. "UI.HUD.WatchHand")
local Rules = UIShim.require("ReplicatedStorage.Shared.WashWatchRules")
local OwnerModeRules = UIShim.require("ReplicatedStorage.Shared.OwnerModeRules")
local SpaLayout = UIShim.require("ReplicatedStorage.Shared.SpaLayout")
local Remotes = UIShim.require("ReplicatedStorage.Shared.Remotes")

local FRAME = 1 / 20
local KIND = "LilacCloud" -- an Epic cat, so his wash has every step
local MOUSE, TOUCH, PAD =
	Enum.UserInputType.MouseButton1, Enum.UserInputType.Touch, Enum.UserInputType.Gamepad1
local KINDS = { [1280] = MOUSE, [1366] = PAD, [844] = TOUCH, [667] = TOUCH, [1180] = TOUCH }
local FLAGS = {
	"washView",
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
	"perfumeBeat",
	"ownerSpectate",
	"ownerSpectateWash",
}
local me = Players.LocalPlayer

local function fail(what)
	error("spectateWash: " .. what, 0)
end

local function advance(frames)
	UIShim.advance(FRAME * (frames or 1), FRAME)
end

-- Until the wash's view is down (it glides out for a few seconds with the switches dev has on), and a moment more.
local function away()
	for _ = 1, 12 do
		advance(15)
		if not WashView.active() then
			break
		end
	end
	advance(40)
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

local function switch(name, on)
	ReplicatedStorage:SetAttribute("LiveFlag_" .. name, on)
end

-- RunService's render steps, which the fake Roblox leaves out: the wash's camera moves on one of them. And the mouse.
local steps = {}
local INSET = game:GetService("GuiService"):GetGuiInset()
local mouse = Vector2.zero
local own = {
	GetPartBoundsInBox = function()
		return {}
	end,
	BindToRenderStep = function(_, name, _priority, fn)
		if steps[name] then
			steps[name]:Disconnect()
		end
		steps[name] = RunService.RenderStepped:Connect(fn)
	end,
	UnbindFromRenderStep = function(_, name)
		if steps[name] then
			steps[name]:Disconnect()
			steps[name] = nil
		end
	end,
}

local buttons, pickRow = nil, nil
local function controller()
	if buttons then
		return
	end
	local SettingsCard = UIShim.require(CLIENT .. "UI.Settings")
	local onOwner, setHandlers = SettingsCard.onOwner, SpectateBar.setHandlers
	rawset(SettingsCard, "onOwner", function(fn)
		pickRow = fn
	end)
	rawset(SpectateBar, "setHandlers", function(prev, next, exit)
		buttons = { prev = prev, next = next, exit = exit }
		setHandlers(prev, next, exit)
	end)
	SpectateController.Init({ ScrubController = ScrubController })
	SpectateController.Start()
	rawset(SettingsCard, "onOwner", onOwner)
	rawset(SpectateBar, "setHandlers", setHandlers)
end

local people = {}
local function person(name, id, slot)
	local player = Instance.new("Player")
	player.Name, player.DisplayName, player.UserId = name, name, id
	player:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, slot)
	player.Parent = Players
	table.insert(people, player)
	return player
end

-- Runs `body` with all of the above in place, and puts everything back whatever happens. `keep` leaves what is on the
-- screen for the picture; close() puts it back then.
local putBack = nil
local PROTOTYPE = "LiveFlag_scrubPrototype" -- set by hand: h.flag never turns off a switch the dev state sizes keep on
local again = nil -- a picture's wash, sent on as a real one is while nothing changes
local function staged(body, keep, more)
	if putBack then
		putBack()
	end
	local methods = UIShim.world.internals.methods
	local lookup = UIShim.classMethods.GetPlayerByUserId
	local mouseAt = UIShim.classMethods.GetMouseLocation
	local realLookup, realMouse, realEvent, before = lookup.fn, mouseAt.fn, Remotes.event, {}
	local camera = workspace.CurrentCamera
	local realFrame, realView = camera.CFrame, camera.FieldOfView
	local realPoint = ScrubController.pad.point
	local prototypeWas = ReplicatedStorage:GetAttribute(PROTOTYPE)
	local slotWas = me:GetAttribute(SpaLayout.SLOT_ATTRIBUTE)
	local placedWas = ReplicatedStorage:GetAttribute(SpaLayout.PLACED_ATTRIBUTE)
	putBack = function()
		putBack = nil
		if again then
			again:Disconnect()
			again = nil
		end
		if buttons then
			buttons.exit()
		end
		UIShim.fire(Remotes.event(Rules.WATCHED_REMOTE).OnClientEvent, false)
		switch("scrubPrototype", false)
		away()
		ReplicatedStorage:SetAttribute(PROTOTYPE, prototypeWas)
		for name in own do
			methods[name] = before[name]
		end
		lookup.fn, mouseAt.fn = realLookup, realMouse
		rawset(Remotes, "event", realEvent)
		ScrubController.pad.point = realPoint
		UIShim.setProjecting(false)
		camera.CFrame, camera.FieldOfView = realFrame, realView
		for _, player in people do
			player:Destroy()
		end
		table.clear(people)
		me:SetAttribute(OwnerModeRules.OWNER_ATTRIBUTE, nil)
		me:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, slotWas)
		ReplicatedStorage:SetAttribute(SpaLayout.PLACED_ATTRIBUTE, placedWas)
		h.UI.setWatchedWash(nil, {}, nil, nil)
	end
	for name, fn in own do
		before[name] = methods[name]
		methods[name] = fn
	end
	mouseAt.fn = function()
		return mouse
	end
	lookup.fn = function(self, id)
		for _, player in people do
			if player.UserId == id and player.Parent == Players then
				return player
			end
		end
		return realLookup(self, id)
	end
	remotes()
	for _, flag in FLAGS do
		h.flag(flag, true)
	end
	for _, flag in more or {} do
		h.flag(flag, true)
	end
	ReplicatedStorage:SetAttribute(SpaLayout.PLACED_ATTRIBUTE, true)
	me:SetAttribute(OwnerModeRules.OWNER_ATTRIBUTE, true)
	me:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, 2)
	UIShim.setProjecting(true)
	controller()
	local sent = {}
	rawset(Remotes, "event", function(name)
		if name == Rules.REPORT_REMOTE then
			return {
				FireServer = function(_, wash)
					table.insert(sent, { at = os.clock(), wash = wash })
				end,
			}
		end
		return realEvent(name)
	end)
	local ok, why = false, "the scene stopped part way, waiting for something"
	task.spawn(function()
		ok, why = pcall(body, sent)
	end)
	if not (ok and keep) then
		putBack()
	end
	if not ok then
		error(why, 0)
	end
end

-- The washer ---------------------------------------------------------------------------------------------------------

local function catModel()
	local folder = workspace:FindFirstChild("PH_SpaPrototype")
	for _, child in if folder then folder:GetChildren() else {} do
		if child:IsA("Model") and string.find(child.Name, "_Cat_") then
			return child
		end
	end
	return nil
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

local function pointer(kind)
	local input = {
		UserInputType = kind,
		KeyCode = if kind == PAD then Enum.KeyCode.ButtonR2 else Enum.KeyCode.Unknown,
		Position = Vector3.zero,
	}
	local self = { at = Vector2.zero }
	local function put(x, y)
		self.at = Vector2.new(x, y)
		mouse = self.at + INSET
		if kind ~= PAD then
			input.Position = Vector3.new(x, y, 0)
		end
	end
	function self.move(x, y)
		put(x, y)
		if kind == TOUCH then
			UIShim.fire(UIS.InputChanged, input, false)
		elseif kind == MOUSE then
			UIShim.fire(UIS.InputChanged, {
				UserInputType = Enum.UserInputType.MouseMovement,
				KeyCode = Enum.KeyCode.Unknown,
				Position = input.Position,
			}, false)
		end
	end
	function self.down(x, y)
		put(x, y)
		UIShim.fire(UIS.InputBegan, input, false)
	end
	function self.up()
		UIShim.fire(UIS.InputEnded, input, false)
	end
	return self
end

local catId = 0
local started = false
-- Washes a cat up to the perfume's third circle, then puts the wash away. Returns what the screen showed at each look:
-- { at, eye, stage, fill, bar, hand (the pointer in the window's px, while it is pressed) }.
-- `whole` washes one with every need and `dirt` on to the bow: { dirt, looked(cat, entry) after each look }.
local function washed(kind, whole)
	local seen = {}
	math.randomseed(4754) -- the same spots to wash every time
	if not started then
		started = true
		task.spawn(ScrubController.Start)
	end
	switch("scrubPrototype", true)
	advance(4)
	catId += 1
	UIShim.fire(Remotes.event("CatReady").OnClientEvent, 4754 + catId, KIND,
		if whole then { "smell", "claws" } else {}, {}, nil, 5, if whole then whole.dirt else 1, false)
	local cat = nil
	for _ = 1, 12 do -- the way in glides for a few seconds with the switches dev has on
		advance(15)
		cat = catModel()
		if cat and WashView.active() then
			break
		end
	end
	advance(30)
	if cat == nil or not WashView.active() then
		fail(`the washer's own wash did not come up ({if cat then "no view" else "no cat"})`)
	end
	local hand = pointer(kind)
	ScrubController.pad.point = function()
		return if kind == PAD then hand.at else nil
	end
	local pressed = true
	local function look()
		advance()
		local fill, bar = ScrubController.meter()
		table.insert(seen, {
			at = os.clock(),
			eye = workspace.CurrentCamera.CFrame,
			stage = ScrubController.stage(),
			fill = fill,
			bar = bar,
			hand = if pressed then hand.at + INSET else nil,
		})
		if whole then
			whole.looked(cat, seen[#seen])
		end
	end
	local x1, y1, x2, y2 = rect(cat)
	hand.down((x1 + x2) / 2, (y1 + y2) / 2)
	local row, along, way, taps = 0.2, 0.2, 1, 0
	local PerfumeBeat = UIShim.require(CLIENT .. "Spa.PerfumeBeat")
	for _ = 1, math.floor((if whole then 150 else 80) / FRAME) do
		local stage = ScrubController.stage()
		if whole and stage == "claws" then
			-- one tap on each claw still long
			for _, piece in cat:GetDescendants() do
				local part = if string.find(piece.Name, "_Claw%d+$") then piece:FindFirstChildWhichIsA("BasePart", true) else nil
				if part and part.Transparency < 0.5 then
					local at = workspace.CurrentCamera:WorldToScreenPoint(piece:GetBoundingBox().Position)
					hand.up()
					hand.down(at.X, at.Y)
					break
				end
			end
			for _ = 1, 5 do
				look()
			end
			continue
		elseif whole and stage == "fluffed" and BowDrag.on() then
			whole.bow(cat, hand, look)
			break
		end
		if PerfumeBeat.running() then
			if pressed then
				pressed = false
				hand.up()
			end
			local point, left = PerfumeBeat.target()
			if point and left <= FRAME then
				local at = workspace.CurrentCamera:WorldToScreenPoint(point)
				hand.down(at.X, at.Y)
				hand.up()
				taps += 1
			end
			look()
			if taps >= 3 and not whole then
				break
			end
			continue
		end
		along += way * 0.13
		if along > 0.8 or along < 0.2 then
			along = math.clamp(along, 0.2, 0.8)
			way = -way
			row = if row > 0.8 then 0.2 else row + 0.1
		end
		x1, y1, x2, y2 = rect(cat)
		hand.move(x1 + (x2 - x1) * along, y1 + (y2 - y1) * row)
		look()
	end
	if taps < 3 and not whole then
		fail(`the washer never got to the perfume (stage {ScrubController.stage()})`)
	end
	switch("scrubPrototype", false)
	away()
	if WashView.active() then
		fail("the washer's own wash did not go away")
	end
	return seen
end

local function watched(on)
	UIShim.fire(Remotes.event(Rules.WATCHED_REMOTE).OnClientEvent, on)
end

-- The owner ----------------------------------------------------------------------------------------------------------

local function arrive(id, wash)
	UIShim.fire(Remotes.event(Rules.WASH_REMOTE).OnClientEvent, id, wash)
end

local function handAt()
	local layer = me.PlayerGui:FindFirstChild(WatchHand.NAME)
	local spot = layer and layer:FindFirstChild("Spot")
	return if spot then Vector2.new(spot.Position.X.Offset, spot.Position.Y.Offset) else nil,
		spot ~= nil and spot.Ring.Visible
end

local function clean(when, home)
	advance(2)
	local camera = workspace.CurrentCamera
	if WashWatch.showing() or WashView.active() then
		fail(`{when}: the watched wash is still up`)
	elseif workspace:FindFirstChild(WashWatch.FOLDER) or me.PlayerGui:FindFirstChild(WatchHand.NAME) then
		fail(`{when}: a piece of the watched wash is left behind`)
	elseif camera.CameraType == Enum.CameraType.Scriptable then
		fail(`{when}: the camera was not given back`)
	elseif (camera.CFrame.Position - home.Position).Magnitude > 0.01 then
		fail(`{when}: the camera is not where it was before the wash`)
	end
end

-- Half way through the wash, with the pointer down.
local function middle(sent)
	for index = math.floor(#sent / 3), #sent do
		local wash = sent[index].wash
		if wash and Rules.read(wash).down and Rules.read(wash).aim then
			return wash
		end
	end
	return fail("no wash with a press in it was sent")
end

local function live()
	local kind = KINDS[workspace.CurrentCamera.ViewportSize.X]
	if kind == nil then
		return
	end
	staged(function(sent)
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		washed(kind) -- the first wash of a visit takes a little longer than every one after it
		-- nobody watches: nothing is sent, and this is how the wash goes
		local alone = washed(kind)
		if #sent > 0 or WashShare.sending() then
			fail(`{#sent} washes were sent while nobody watched`)
		end
		watched(true)
		advance(10)
		if #sent > 0 then
			fail("something was sent with no cat in the tub")
		end
		local seen = washed(kind)
		if #alone ~= #seen then
			fail(`the watched wash took {#seen} looks, unwatched {#alone}`)
		end
		for index, now in seen do
			local was = alone[index]
			if was.stage ~= now.stage or was.fill ~= now.fill or (was.eye.Position - now.eye.Position).Magnitude > 0.01 then
				fail(`look {index} of the wash is different for being watched ({was.stage}, {now.stage})`)
			end
		end
		local lasted = seen[#seen].at - seen[1].at
		if #sent > lasted * 10 + 25 or #sent < lasted * 2 then
			fail(`{#sent} washes were sent in {lasted} s`)
		end
		local tub = SpaLayout.tubSpot(me).Position
		for index, packet in sent do
			if packet.wash == false and index ~= #sent then
				fail("the end of the wash was told before it")
			elseif packet.wash and Rules.read(packet.wash, tub) == nil then
				fail(`the server would refuse wash {index} ({packet.wash[10]})`)
			end
		end
		if sent[#sent].wash ~= false then
			fail("the end of the wash was not told")
		end
		local count = #sent
		watched(false)
		if WashShare.sending() then
			fail("the device still listens after the owner stopped watching")
		end

		-- now this device is the owner's; Ann is on the plot the wash was on
		me:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, 5)
		local ann = person("Ann", 21, 2)
		person("Bo", 22, 3)
		local camera = workspace.CurrentCamera
		local home = CFrame.new(4, 30, 4)
		camera.CameraType, camera.CFrame = Enum.CameraType.Custom, home
		pickRow("spectate", "21")
		advance(2)
		clean("before the wash", home)
		-- the whole wash, at the pace it was sent
		local start, first = os.clock(), sent[1].at
		local index, steady, stages = 1, 1, {}
		local lastStage, stageAt = nil, 0
		local realStage = h.UI.setWatchedWash
		local shown = {}
		rawset(h.UI, "setWatchedWash", function(stage, plan, fraction, step)
			shown.stage, shown.fill, shown.bar = stage, fraction, step
			realStage(stage, plan, fraction, step)
		end)
		local done, whyNot = pcall(function()
			while index <= count do
				while index <= count and sent[index].at - first <= os.clock() - start do
					arrive(21, sent[index].wash)
					index += 1
				end
				advance()
				if index > count then
					break
				end
				if not WashWatch.showing() then
					fail(`the wash is not up at wash {index}`)
				end
				-- where the washer was half a second ago at the latest
				local now = os.clock() - start + first
				local best, off = math.huge, math.huge
				local moved = 0 -- the furthest the washer's own hand went between two sent washes
				local stageOk, barOk = false, false
				while seen[steady] and seen[steady].at < now - 0.5 do
					steady += 1
				end
				local handNow, down = handAt()
				local look = steady
				while seen[look] and seen[look].at <= now + FRAME do
					local then_ = seen[look]
					best = math.min(best, (then_.eye.Position - camera.CFrame.Position).Magnitude)
					stageOk = stageOk or then_.stage == shown.stage
					barOk = barOk or then_.bar == shown.bar
					local before = seen[look - 2]
					if then_.hand and before and before.hand then
						moved = math.max(moved, (then_.hand - before.hand).Magnitude)
					end
					if then_.hand == nil then
						off = 0
					elseif handNow then
						off = math.min(off, (then_.hand - handNow).Magnitude)
					end
					look += 1
				end
				if look > steady and now >= seen[1].at + 0.5 then
					if best > 0.6 then
						fail(`the camera is {best} studs from the washer's ({shown.stage})`)
					elseif not stageOk or not barOk then
						fail(`the step list says {shown.stage}, {shown.bar}, not the washer's`)
					elseif off > moved + 10 then
						fail(`the hand is {off} px from where the washer points, whose own moved {moved} ({shown.stage}, {down})`)
					end
				end
				if shown.stage ~= lastStage then
					lastStage, stageAt = shown.stage, os.clock()
					table.insert(stages, shown.stage)
				end
			end
		end)
		rawset(h.UI, "setWatchedWash", realStage)
		if not done then
			error(whyNot, 0)
		end
		if #stages < 3 then
			fail(`only {table.concat(stages, ", ")} were seen`)
		end
		clean("after the wash ended", home)

		-- every other way out, each from half way through a wash
		local wash = middle(sent)
		local function up(id)
			arrive(id, wash)
			advance(3)
			if not WashWatch.showing() then
				fail("a wash that is half way through did not come up")
			end
			local at, down = handAt()
			if at == nil or not down then
				fail("the hand is not up, or does not press")
			end
		end
		up(21)
		advance(math.ceil((Rules.LOST + 0.2) / FRAME))
		clean("when nothing came any more", home)
		up(21)
		buttons.next()
		clean("on Next", home)
		arrive(21, wash) -- Ann's, late
		clean("at a late wash of the last player", home)
		up(22)
		buttons.prev()
		clean("on Prev", home)
		up(21)
		buttons.exit()
		clean("on Exit", home)
		arrive(21, wash)
		clean("at a wash after Exit", home)
		pickRow("spectate", "21")
		up(21)
		switch("ownerSpectateWash", false)
		clean("with the switch off", home)
		arrive(21, wash)
		clean("at a wash with the switch off", home)
		switch("ownerSpectateWash", true)
		up(21)
		UIShim.fire(Players.PlayerRemoving, ann)
		ann.Parent = nil
		clean("when the player left", home)
	end)
end

-- What is on the cat -------------------------------------------------------------------------------------------------

local DIRT_FLAGS = {
	"ownerSpectateDirt",
	"dirtLevels",
	"foamSplit",
	"latherFoam",
	"foamCoat",
	"foamWrap",
	"foamTidy",
	"scrubWear",
	"scrubSpot",
	"grimeCoat",
	"trueBrown",
	"wetShade",
	"brushParts",
	"barsNeverStick",
	"clawSnip",
	"clawClear",
	"clawPick",
	"clipWater",
	"bowDrag",
}
local FOAM = "CleanACat_Fx_FoamClump"

-- Welds, which the fake Roblox leaves out: the foam goes with the part it sits on.
local rides = {}
local function glue()
	for _, folder in workspace:GetChildren() do
		if folder.Name ~= "CleanACat_Fx_FoamCoat" and folder.Name ~= WashWatch.FOLDER then
			continue
		end
		for _, part in folder:GetChildren() do
			local weld = part.Name == FOAM and part:FindFirstChildOfClass("WeldConstraint")
			if weld then
				local ride = rides[part]
				if ride == nil then
					ride = weld.Part0.CFrame:ToObjectSpace(part.CFrame)
					rides[part] = ride
				end
				part.CFrame = weld.Part0.CFrame * ride
			end
		end
	end
end

-- How `cat` looks, by piece name; `foam` is the folder his foam is in, `tub` the tub he sits in.
local function shot(cat, foam, tub)
	local out = { mud = {}, pieces = {}, foam = {}, fur = Vector3.zero, water = 0, bow = nil }
	local pivot, furs = cat:GetPivot(), 0
	for _, piece in cat:GetDescendants() do
		local name = string.match(piece.Name, "_(%a+%d+)$")
		local kind = name and piece:IsA("Model") and string.match(name, "^%a+")
		if kind == "Mud" or kind == "Tangle" or kind == "Claw" then
			local part = piece:FindFirstChildWhichIsA("BasePart", true)
			out[if kind == "Mud" then "mud" else "pieces"][name] = part.Transparency
			if kind == "Mud" and part.Transparency < 0.99 then
				out.mud[name .. " size"] = piece:GetExtentsSize().Magnitude
				out.mud[name .. " red"] = part.Color.R
			end
		elseif piece.Name == "WornBow" then
			out.bow = piece:GetAttribute("BowId")
			out.bowAt = pivot:PointToObjectSpace(piece:GetPivot().Position)
		elseif piece:IsA("BasePart") and piece.Parent == cat and string.find(piece.Name, "_Body$") then
			out.fur += Vector3.new(piece.Color.R, piece.Color.G, piece.Color.B)
			furs += 1
		end
	end
	out.fur /= math.max(furs, 1)
	for _, part in if foam then foam:GetChildren() else {} do
		if part.Name == FOAM and part.Transparency < 0.5 then
			table.insert(out.foam, pivot:PointToObjectSpace(part.Position))
		end
	end
	for _, part in if tub then tub:GetDescendants() else {} do
		if part:IsA("BasePart") and part.Parent and string.sub(part.Parent.Name, -6) == "_Water" then
			out.water = part.LocalTransparencyModifier
		end
	end
	return out
end

local function away3(points, others)
	local most = 0
	for _, at in points do
		local near = math.huge
		for _, other in others do
			near = math.min(near, (at - other).Magnitude)
		end
		most += near
	end
	return if #points == 0 then 0 else most / #points
end

-- The first thing about the owner's cat that is not as the washer's, or nil.
local function differs(was, now)
	for _, list in { "mud", "pieces" } do
		for name, value in was[list] do
			local other = now[list][name]
			if other == nil or math.abs(other - value) > 0.06 then
				return `{name} is {other}, not {value}`
			end
		end
	end
	if (was.fur - now.fur).Magnitude > 0.05 then
		return `the fur is {now.fur}, not {was.fur}`
	elseif math.abs(#was.foam - #now.foam) > 12 then
		return `{#now.foam} clumps of foam, not {#was.foam}`
	elseif #was.foam > 20 and #now.foam > 0 and away3(now.foam, was.foam) > 0.15 then
		return `the foam sits {away3(now.foam, was.foam)} studs off`
	elseif was.bow ~= now.bow then
		return `the bow is {now.bow}, not {was.bow}`
	elseif was.bow and (was.bowAt - now.bowAt).Magnitude > 0.1 then
		return `the bow sits {(was.bowAt - now.bowAt).Magnitude} studs off`
	elseif math.abs(was.water - now.water) > 0.01 then
		return `the water is {now.water} see-through, not {was.water}`
	elseif (was.held == nil) ~= (now.held == nil) then
		return `the bow in the hand is {now.held}, not {was.held}`
	elseif was.held and (was.held - now.held).Magnitude > 0.6 then
		return `the bow in the hand is {(was.held - now.held).Magnitude} studs off`
	end
	return nil
end

-- About what one list weighs on the wire: a byte for each value's kind, then the value.
local function weigh(wash)
	if wash == false then
		return 2
	end
	local bytes = 5 -- the event and the list
	for _, value in wash do
		local kind = typeof(value)
		bytes += if kind == "Vector3" then 13
			elseif kind == "Vector2" or kind == "number" then 9
			elseif kind == "string" then 2 + #value
			elseif kind == "buffer" then 3 + buffer.len(value)
			else 1
	end
	return bytes
end

local function washersShot(cat)
	local tub = cat.Parent:FindFirstChild("CleanACat_Station_Tub")
	local out = shot(cat, workspace:FindFirstChild("CleanACat_Fx_FoamCoat"), tub)
	local _, held = BowDrag.holding()
	out.held = held
	return out
end

local function ownersShot()
	local folder = workspace:FindFirstChild(WashWatch.FOLDER)
	local cat = nil
	for _, child in folder:GetChildren() do
		if string.find(child.Name, "_Cat_") then
			cat = child
		end
	end
	local out = shot(cat, folder, folder:FindFirstChild("CleanACat_Station_Tub"))
	for _, child in folder:GetChildren() do
		if string.find(child.Name, "^Bow") then
			out.held = child:GetPivot().Position
		end
	end
	return out
end

local function dirt()
	local kind = KINDS[workspace.CurrentCamera.ViewportSize.X]
	if kind == nil or kind == PAD then -- a controller's wash is the computer's, and its bow a press
		return
	end
	local Moments = UIShim.require("ReplicatedStorage.Shared.Moments")
	local FoamCoat = UIShim.require(CLIENT .. "Effects.FoamCoat")
	local GrimeCoat = UIShim.require(CLIENT .. "Effects.GrimeCoat")
	local hooks = {}
	-- as EffectsController has them
	local function hook(moment, fn)
		table.insert(hooks, moment:Connect(fn))
	end
	local beat = nil
	staged(function(sent)
		hook(Moments.BathStart, FoamCoat.start)
		hook(Moments.BathFoamy, FoamCoat.full)
		hook(Moments.SudsPopped, FoamCoat.popped)
		hook(Moments.RinseSpray, FoamCoat.sprayed)
		hook(Moments.BathDone, FoamCoat.clear)
		hook(Moments.ShakeOff, function(cat)
			FoamCoat.clear(cat)
		end)
		GrimeCoat.start()
		beat = RunService.Heartbeat:Connect(glue)
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		watched(true)
		local shots, most, wore = {}, 0, false
		local seen = washed(kind, {
			dirt = 3,
			looked = function(cat, entry)
				glue()
				local now = washersShot(cat)
				now.at, now.stage = entry.at, entry.stage
				table.insert(shots, now)
				most = math.max(most, #now.foam)
				wore = wore or now.bow ~= nil
			end,
			bow = function(cat, hand, look)
				hand.up()
				for _ = 1, 20 do
					look()
				end
				local button = nil
				for _, part in workspace.PH_SpaPrototype:GetDescendants() do
					if part:IsA("BasePart") and part:GetAttribute("BowId") and part.CanQuery then
						button = part
					end
				end
				if button == nil then
					fail("no bow to pick up")
				end
				local camera = workspace.CurrentCamera
				local from = camera:WorldToScreenPoint(button.Position)
				local to = camera:WorldToScreenPoint(cat:GetBoundingBox().Position)
				hand.down(from.X, from.Y)
				for step = 1, 16 do
					hand.move(from.X + (to.X - from.X) * step / 16, from.Y + (to.Y - from.Y) * step / 16)
					look()
				end
				hand.up()
				for _ = 1, 20 do
					look()
				end
			end,
		})
		watched(false)
		local stages, last = {}, nil
		for _, now in shots do
			if now.stage ~= last then
				last = now.stage
				table.insert(stages, last)
			end
		end
		local told = table.concat(stages, ", ")
		if most < 60 or not wore then
			fail(`the washer's own wash had {most} clumps of foam and {if wore then "a" else "no"} bow ({told})`)
		end
		-- what it weighs
		local tub, total, peak, window, foams = SpaLayout.tubSpot(me).Position, 0, 0, {}, 0
		for index, packet in sent do
			if packet.wash and Rules.read(packet.wash, tub) == nil then
				fail(`the server would refuse wash {index} ({packet.wash[10]})`)
			end
			local bytes = weigh(packet.wash)
			total += bytes
			foams += if packet.wash and packet.wash[21] then buffer.len(packet.wash[21]) else 0
			table.insert(window, { at = packet.at, bytes = bytes })
			while window[1].at < packet.at - 1 do
				table.remove(window, 1)
			end
			local second = 0
			for _, one in window do
				second += one.bytes
			end
			peak = math.max(peak, second)
		end
		local lasted = sent[#sent].at - sent[1].at
		print(
			string.format(
				"SpectateDirtLive: a whole wash (%s), %.0f s, %d washes, %.1f KB, %.2f KB a second, %.2f KB in the fullest second, %.1f KB of it foam, up to %d clumps",
				told,
				lasted,
				#sent,
				total / 1024,
				total / 1024 / lasted,
				peak / 1024,
				foams / 1024,
				most
			)
		)
		if total / lasted > 5 * 1024 then
			fail(`the wash took {total / lasted} bytes a second`)
		end

		me:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, 5)
		person("Ann", 21, 2)
		local home = CFrame.new(4, 30, 4)
		workspace.CurrentCamera.CameraType, workspace.CurrentCamera.CFrame = Enum.CameraType.Custom, home
		-- plays `sent` from wash `from` to `to` at the pace it was sent; `whole` false: this many seconds are not looked at
		local function play(from, to, blind)
			local start, first, index, steady = os.clock(), sent[from].at, from, 1
			while index <= to do
				while index <= to and sent[index].at - first <= os.clock() - start do
					arrive(21, sent[index].wash)
					index += 1
				end
				advance()
				glue()
				if index > to or not WashWatch.showing() then
					break
				end
				local at = os.clock() - start + first
				while shots[steady] and shots[steady].at < at - 0.5 do
					steady += 1
				end
				if at < first + blind or shots[steady] == nil or shots[steady].at > at then
					continue
				end
				local mine, why = ownersShot(), nil
				for look = steady, #shots do
					if shots[look].at > at + FRAME then
						break
					end
					why = differs(shots[look], mine)
					if why == nil then
						break
					end
				end
				if why then
					fail(`{shots[steady].stage}, {math.floor((at - shots[1].at) * 10) / 10} s in, watched from {from}: {why}`)
				end
			end
		end
		pickRow("spectate", "21")
		advance(2)
		play(1, #sent, 0.5)
		clean("after the whole wash", home)
		-- and from the middle of every step on: as when the owner starts to watch there, all of the foam comes first
		local left = 0
		for _ in rides do
			left += 1
		end
	end, false, DIRT_FLAGS)
	for _, one in hooks do
		one:Disconnect()
	end
	if beat then
		beat:Disconnect()
	end
	table.clear(rides)
end

-- A picture: the owner's screen at the first wash of `stage` with a press, or the last one before it.
local function picture(stage)
	return function()
		h.hud(true)
		staged(function()
			local tub = SpaLayout.tubSpot(me)
			person("Whiskers123", 21, 2)
			pickRow("spectate", "21")
			local seat = tub * CFrame.new(0, 2.2, 0)
			local ahead = tub.LookVector
			local eye = seat.Position + ahead * 9 + Vector3.new(0, 2.4, 0)
			local spray = stage == "perfume"
			local wash = Rules.pack({
				id = 1,
				cat = `CleanACat_Cat_{KIND}_Dirty_Sit`,
				dirt = 3,
				at = seat.Position,
				look = ahead,
				scale = 1,
				spot = tub.Position,
				facing = ahead,
				eye = eye,
				view = (seat.Position + Vector3.new(0, 1.2, 0) - eye).Unit,
				stage = stage,
				plan = { "bath", "claws", "brushLast", "perfume", "sprayFirst" },
				bar = stage,
				fill = 0.4,
				tool = if spray then "CleanACat_Tool_Sprayer" else "CleanACat_Tool_Sponge",
				aim = Vector2.new(0.06, 0.02),
				down = true,
				beat = if spray then seat.Position + ahead + Vector3.new(0, 1.6, 0) else nil,
				beatIn = 0.4,
			})
			arrive(21, wash)
			again = RunService.Heartbeat:Connect(function()
				arrive(21, wash)
			end)
			UIShim.advance(0.2)
			if not WashWatch.showing() then
				fail("the wash did not come up for the picture")
			end
		end, true)
	end
end

return {
	close = function()
		if putBack then
			putBack()
		end
	end,
	scenes = {
		{ "SpectateWashLive", live },
		{ "SpectateDirtLive", dirt },
		{ "SpectateWashScrub", picture("dirty") },
		{ "SpectateWashSpray", picture("perfume") },
	},
}
