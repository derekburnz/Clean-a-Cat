--!nocheck
-- DryPatches (issue 5186, switch dryPatches; Derek 2026-12-29: "you have to dry off parts of cat that are wet to
-- increase progress bar faster (if they just shoot same spot make it slow)", "make the cat turn when doing it", and of
-- the wash "make sure ... it actually is finishable and we don't run into bugs like cat still needing some progress but
-- not turned to the side that needs it"): the real ScrubController dries real cat models. It fails (a script error,
-- which the gate counts) when, with the switch on:
--   * a dry is not over in time for a hand that sweeps, goes for the marked spot, stays on one spot or fumbles (random
--     places, lifts and rests), by touch, mouse or controller, the cat knocked to a wrong angle on the way
--   * the bar goes back, or stands still while the dryer blows
--   * he rests with a dry side in hand while another is damp, was not shown from all four sides, or faces away after
--   * staying on one spot is not at least 1.7 times as slow as sweeping, or the best dryer is no quicker
--   * the show-how finger points at another place than the dot
--   * the "hold to clean" hand (pressHand) comes up where the player let go, beside the dot and the finger
--   * a damp patch, or the dot, is left over once he is dry
--   * a whole wash, mud to dry coat, with the longer wash (washThorough) on too, is not over in time
-- and when a new save's first cats, or the switch off, do not get the old dry of 3.5 seconds with no patches.
-- Nothing is drawn; the scenes show no window. One size: a dry is the same work at each.
local h = ...

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local UIShim = h.UIShim
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local Remotes = UIShim.require("ReplicatedStorage.Shared.Remotes")
local LiveFlags = UIShim.require("ReplicatedStorage.Shared.LiveFlags")
local ScrubController = UIShim.require(CLIENT .. "Controllers.ScrubController")

local FRAME = 1 / 20
local SPEED = 5 -- studs a second the pointer moves over the cat
local FLAGS = {
	"washMeter",
	"handDryer",
	"dryHold",
	"drySlow",
	"dryOwn",
	"dryShake",
	"faceFront",
	"toolsBoard",
	"toolLevels",
	"dryerLevels",
	"everyTip",
	"dryPatches",
	"pressHand",
}
local TOUCH, MOUSE = Enum.UserInputType.Touch, Enum.UserInputType.MouseButton1
local PAD = Enum.UserInputType.Gamepad1

local function fail(what)
	error("dryPatches: " .. what, 0)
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

local function tiles()
	local folder = workspace:FindFirstChild("CleanACat_Fx_Damp")
	return if folder then #folder:GetChildren() else 0
end

local function pointer(kind)
	local at = Vector3.zero
	local mine = { UserInputType = kind, KeyCode = Enum.KeyCode.Unknown, Position = at }
	local mouse = {
		UserInputType = Enum.UserInputType.MouseMovement,
		KeyCode = Enum.KeyCode.Unknown,
		Position = at,
	}
	if kind == PAD then
		mine.KeyCode = Enum.KeyCode.ButtonR2
	end
	local self = { held = false }
	function self.at()
		return at
	end
	function self.move(x, y)
		at = Vector3.new(x, y, 0)
		if kind == TOUCH then
			mine.Position = at
			UIShim.fire(UIS.InputChanged, mine, false)
		elseif kind == MOUSE then
			mouse.Position = at
			UIShim.fire(UIS.InputChanged, mouse, false)
		end
	end
	function self.down(x, y)
		self.move(x, y)
		mine.Position = at
		self.held = true
		UIShim.fire(UIS.InputBegan, mine, false)
	end
	function self.up()
		self.held = false
		UIShim.fire(UIS.InputEnded, mine, false)
	end
	function self.point()
		return if kind == PAD then Vector2.new(at.X, at.Y) else nil
	end
	return self
end

-- his box on the screen, and the pixels one stud takes there
local function rect(cat)
	local box, size = cat:GetBoundingBox()
	local camera = workspace.CurrentCamera
	local wide = math.max(size.X, size.Z) / 2
	local right, up = camera.CFrame.RightVector * wide, camera.CFrame.UpVector * size.Y / 2
	local a = camera:WorldToScreenPoint(box.Position - right + up)
	local b = camera:WorldToScreenPoint(box.Position + right - up)
	return a.X, a.Y, b.X, b.Y, (b.X - a.X) / (2 * wide)
end

local HANDS = {}
-- rows over the whole cat, up and down again: a player who does not look at the patches
function HANDS.sweep(hand)
	local along, way, row, down = 0.5, 1, 0.2, 1
	return function()
		local x1, y1, x2, y2, stud = rect(catModel())
		along += way * SPEED * FRAME * stud / (x2 - x1)
		if along > 0.8 or along < 0.2 then
			along, way = math.clamp(along, 0.2, 0.8), -way
			row += 0.2 * down
			if row > 0.85 or row < 0.15 then
				down, row = -down, math.clamp(row, 0.15, 0.85)
			end
		end
		hand.move(x1 + (x2 - x1) * along, y1 + (y2 - y1) * row)
	end
end
-- the middle of the cat, for ever
function HANDS.hold(hand)
	return function()
		local x1, y1, x2, y2 = rect(catModel())
		hand.move((x1 + x2) / 2, y1 + (y2 - y1) * 0.55)
	end
end
-- goes for the damp place the game points at
function HANDS.aim(hand)
	return function()
		local _, _, _, _, stud = rect(catModel())
		local to = workspace.CurrentCamera:WorldToScreenPoint((ScrubController.hintSpot()))
		local way = Vector3.new(to.X, to.Y, 0) - hand.at()
		local go = SPEED * FRAME * stud
		if way.Magnitude > go then
			way = way.Unit * go
		end
		hand.move(hand.at().X + way.X, hand.at().Y + way.Y)
	end
end
-- a small child: a random place every half second, off him too, and the finger up a third of the time
function HANDS.fumble(hand)
	local random, frames = Random.new(5186), 0
	return function()
		frames += 1
		if frames % 10 ~= 1 then
			return
		end
		local x1, y1, x2, y2 = rect(catModel())
		local x = x1 + (x2 - x1) * random:NextNumber(-0.2, 1.2)
		local y = y1 + (y2 - y1) * random:NextNumber(-0.1, 1.1)
		if hand.held then
			hand.up()
		end
		if random:NextNumber() > 0.33 then
			hand.down(x, y)
		end
	end
end

-- the camera before his face; returns the way he faces
local function frameOn(cat)
	local box, size = cat:GetBoundingBox()
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 50
	local front = cat:GetPivot().LookVector
	camera.CFrame = CFrame.lookAt(
		box.Position + front * (size.Magnitude * 1.3 + 2) + Vector3.new(0, 1, 0),
		box.Position
	)
	return front
end

local catId = 5186000
local function toDry(kind, long)
	catId += 1
	UIShim.fire(
		Remotes.event("CatReady").OnClientEvent,
		catId,
		kind,
		{},
		{},
		nil,
		5,
		4,
		false,
		long
	)
	advance(4)
	local cat = catModel()
	if cat == nil then
		fail(`{kind}: no cat in the tub`)
	end
	local front = frameOn(cat)
	for turn = 1, 400 do
		if select(2, ScrubController.meter()) == "dry" then
			return cat, front
		end
		if turn % 10 == 1 and ScrubController.stage() ~= "fluffed" then
			workspace:SetAttribute(
				"CleanACat_TestStep",
				(workspace:GetAttribute("CleanACat_TestStep") or 0) + 1
			)
		end
		advance()
	end
	fail(`{kind}: the dry never came (stage {ScrubController.stage()})`)
end

-- Dries one cat; returns the seconds it took.
local function dry(use, kind, input, name, most, knock)
	local label = `{kind}, {input.Name}, {name}{if knock then ", knocked" else ""}`
	local cat, front = toDry(kind, true)
	advance(12) -- he stands still at his front
	if tiles() < 20 then
		fail(`{label}: only {tiles()} damp patches on him`)
	end
	-- the show-how finger and the dot name one place (a box beside the spot sends the finger to its middle)
	local spot, box = ScrubController.hintSpot()
	local dot = workspace:FindFirstChild("PH_SideDot", true)
	if dot == nil then
		fail(`{label}: no dot on a damp cat nobody dries`)
	end
	local dotAt = dot.Adornee.Position
	if spot == nil or box ~= nil or (spot - dotAt).Magnitude > 0.3 then
		fail(`{label}: the finger points at {spot}, the dot is at {dotAt}`)
	end
	local hand = pointer(input)
	use(hand)
	local x1, y1, x2, y2 = rect(cat)
	hand.down((x1 + x2) / 2, (y1 + y2) / 2)
	local go = HANDS[name](hand)
	local shown, before, same, off = {}, 0, 0, 0
	local took = nil
	for frame = 1, math.floor(most / FRAME) do
		go()
		advance()
		local fill, step = ScrubController.meter()
		if step ~= "dry" or fill >= 1 then
			took = frame * FRAME
			break
		end
		if fill < before - 1e-6 then
			fail(`{label}: the bar went back from {before} to {fill}`)
		end
		same = if fill <= before + 1e-6 and hand.held and name ~= "fumble" then same + 1 else 0
		if same > 3 then
			fail(`{label}: the bar stood at {fill} while the dryer blew`)
		end
		before = fill
		local own = cat:GetPivot():VectorToObjectSpace(front)
		local square = math.max(math.abs(own.X), math.abs(own.Z)) > math.cos(math.rad(2))
		off = if square then 0 else off + 1
		if off > 1 / FRAME then
			fail(`{label}: he stood at an angle for a second at {fill}`)
		end
		if square then
			shown[if math.abs(own.X) > math.abs(own.Z)
				then (if own.X > 0 then "right" else "left")
				else (if own.Z > 0 then "back" else "front")] =
				true
		end
		if knock and frame % 50 == 25 then
			cat:PivotTo(cat:GetPivot() * CFrame.Angles(0, 0.8, 0))
		end
	end
	hand.up()
	if took == nil then
		fail(`{label}: still at {before} after {most} s`)
	end
	for _, side in { "front", "right", "back", "left" } do
		if not shown[side] then
			fail(`{label}: his {side} was never shown`)
		end
	end
	advance(30)
	if tiles() > 0 then
		fail(`{label}: {tiles()} damp patches left on a dry cat`)
	end
	for _, item in workspace:GetDescendants() do
		if item.Name == "PH_SideDot" then
			fail(`{label}: the dot stayed on a dry cat`)
		end
	end
	if cat:GetPivot().LookVector:Dot(front) < math.cos(math.rad(2)) then
		fail(`{label}: he does not face the front once dry`)
	end
	print(`dryPatches: {label}: dry in {took} s`)
	return took
end

local function old(use, label, long)
	toDry("Mittens", long)
	if tiles() > 0 then
		fail(`{label}: damp patches in the old dry`)
	end
	local hand = pointer(TOUCH)
	use(hand)
	local x1, y1, x2, y2 = rect(catModel())
	hand.down((x1 + x2) / 2, (y1 + y2) / 2)
	local took = 0
	while
		select(2, ScrubController.meter()) == "dry"
		and ScrubController.meter() < 1
		and took < 10
	do
		advance()
		took += FRAME
	end
	hand.up()
	if math.abs(took - 3.5) > 2 * FRAME + 1e-6 then
		fail(`{label}: the old dry took {took} s, not 3.5`)
	end
	advance(30)
end

local function own(ids)
	for _, id in { "DryerL2", "DryerL3" } do
		Players.LocalPlayer:SetAttribute("Tool_" .. id, if table.find(ids, id) then true else nil)
	end
end

-- The player lets go half way with the pointer still on him: one sign, on a wet place.
local function letGo(use, input)
	local label = `Mittens, {input.Name}, let go`
	local cat = toDry("Mittens", true)
	local rest = nil
	local heard = ScrubController.restingOnCat:Connect(function(at)
		rest = at
	end)
	local hand = pointer(input)
	use(hand)
	local x1, y1, x2, y2 = rect(cat)
	for turn = 1, 3 do
		hand.down((x1 + x2) / 2, (y1 + y2) / 2)
		advance(14)
		hand.up()
		hand.move((x1 + x2) / 2 + 1, (y1 + y2) / 2)
		advance(30)
		if tiles() == 0 then
			fail(`{label}: dry before he was let go {turn} times`)
		end
		if rest ~= nil then
			fail(`{label}: the hold hand is at {rest}, not on the wet place`)
		end
		local spot, box = ScrubController.hintSpot()
		local dot = workspace:FindFirstChild("PH_SideDot", true)
		if
			dot == nil
			or spot == nil
			or box ~= nil
			or (spot - dot.Adornee.Position).Magnitude > 0.3
		then
			fail(
				`{label}: the finger points at {spot}, the dot is at {dot and dot.Adornee.Position}`
			)
		end
	end
	heard:Disconnect()
end

local function starter(use)
	own({})
	local sweep = dry(use, "Mittens", TOUCH, "sweep", 20)
	local hold = dry(use, "Mittens", TOUCH, "hold", 40)
	if hold < sweep * 1.7 then
		fail(`one spot took {hold} s and a sweep {sweep} s: not slow enough`)
	end
	dry(use, "Mittens", TOUCH, "aim", 20)
	dry(use, "Mittens", TOUCH, "fumble", 60)
	letGo(use, TOUCH)
end

local function devices(use)
	letGo(use, MOUSE)
	dry(use, "Sooty", MOUSE, "sweep", 20, true)
	dry(use, "Jade", MOUSE, "aim", 20)
	dry(use, "Jade", MOUSE, "hold", 40, true)
	dry(use, "Stardust", PAD, "sweep", 20)
	dry(use, "Stardust", PAD, "aim", 20, true)
end

-- The wash's other switches, for one wash from the mud to the dry coat with the longer wash (washThorough, issue 5160).
local WASH = {
	"washPace",
	"starterSlow",
	"scrubFeel",
	"scrubGrit",
	"scrubFair",
	"scrubSpot",
	"scrubReach",
	"scrubWear",
	"scrubTurn",
	"mudTurnNow",
	"mudSight",
	"turnWait",
	"turnClean",
	"turnSure",
	"meterFresh",
	"washTrim",
	"washFinal",
	"barsNeverStick",
	"brushParts",
	"washSides",
	"brushTurn",
	"foamSplit",
	"foamStep",
	"latherFoam",
	"foamTurn",
	"rinseSlow",
	"rinseLocal",
	"foamTidy",
	"rinseNow",
	"rinseSnap",
	"shakeQuick",
	"brushHold",
	"firstLoud",
	"dirtLevels",
	"washThorough",
}

-- One cat from the mud to dry: a sweeping finger that presses again at each new step, and dries as hand `name`.
local function whole(use, kind, name, most)
	catId += 1
	UIShim.fire(Remotes.event("CatReady").OnClientEvent, catId, kind, {}, {}, nil, 5, 4, true, true)
	advance(4)
	local cat = catModel()
	frameOn(cat)
	local hand = pointer(TOUCH)
	use(hand)
	local go = HANDS.sweep(hand)
	local took, last, spent, damp = {}, nil, 0, 0
	while true do
		local _, step = ScrubController.meter()
		if last == "dry" and step ~= "dry" then
			break
		end
		if step ~= last then
			hand.up()
			local x1, y1, x2, y2 = rect(cat)
			hand.down((x1 + x2) / 2, (y1 + y2) / 2)
			last = step
			if step == "dry" then
				go = HANDS[name](hand)
			end
		end
		if step == "dry" then
			damp = math.max(damp, tiles())
		end
		took[step or "between"] = (took[step or "between"] or 0) + FRAME
		spent += FRAME
		if spent > most then
			fail(
				`whole wash of {kind}, {name}: still at {step} {ScrubController.meter()} after {most} s`
			)
		end
		go()
		advance()
	end
	hand.up()
	if damp < 20 then
		fail(`whole wash of {kind}, {name}: no damp patches in its dry`)
	end
	advance(30)
	if tiles() > 0 then
		fail(`whole wash of {kind}, {name}: damp patches left on a dry cat`)
	end
	local words = ""
	for step, seconds in took do
		words ..= `{step} {math.floor(seconds * 10 + 0.5) / 10} s, `
	end
	print(`dryPatches: whole wash of {kind}, {name}: {words}in all {spent} s`)
	return spent
end

local function wholeWash(use)
	for _, flag in WASH do
		h.flag(flag, true)
	end
	own({})
	whole(use, "Mittens", "sweep", 40)
	whole(use, "Jade", "sweep", 40)
	whole(use, "Sooty", "hold", 80)
end

local function rest(use)
	own({})
	local sweep = dry(use, "Cotton", TOUCH, "sweep", 20)
	own({ "DryerL2", "DryerL3" })
	local best = dry(use, "Cotton", TOUCH, "sweep", 20)
	if best > sweep * 0.8 then
		fail(`the best dryer took {best} s, the first {sweep} s`)
	end
	own({})
	old(use, "a new save's first cats", false)
	h.flag("dryPatches", false)
	old(use, "the switch off", true)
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

local started = false
local function staged(body)
	return function()
		h.flag("washView", false)
		if workspace.CurrentCamera.ViewportSize.X ~= 844 or LiveFlags.isOn("washView") then
			return -- one size; dev's switch state has a wash camera the gate has no stand-in for
		end
		for _, flag in FLAGS do
			h.flag(flag, true)
		end
		UIShim.setProjecting(true)
		local pad = ScrubController.pad
		local realPoint, realFrame = pad.point, workspace.CurrentCamera.CFrame
		if not started then
			started = true
			remotes()
			task.spawn(ScrubController.Start) -- never waited for: a wait in it would stop the scene unseen
		end
		local studio = UIShim.classMethods.IsStudio -- the test's step skips are taken only in Studio
		local real = studio.fn
		studio.fn = function()
			return true
		end
		h.flag("scrubPrototype", true)
		advance(4)
		studio.fn = real
		local ok, why = false, "the scene stopped part way, waiting for something"
		task.spawn(function()
			ok, why = pcall(body, function(hand)
				pad.point = hand.point
			end)
		end)
		own({})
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

return {
	scenes = {
		{ "DryPatchesFinish", staged(starter) },
		{ "DryPatchesDevices", staged(devices) },
		{ "DryPatchesRest", staged(rest) },
		{ "DryPatchesWhole", staged(wholeWash) },
	},
	close = function()
		for _, list in { FLAGS, WASH } do
			for _, name in list do
				h.flag(name, false)
			end
		end
	end,
}
