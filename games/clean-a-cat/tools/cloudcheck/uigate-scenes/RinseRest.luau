--!nocheck
-- RinseRest (issue 5210, switch rinseRest): the real ScrubController rinses real cat models under a finger that rests
-- where it is, sent to UserInputService. At two thirds of the bar he turns, the finger on the side of his face then
-- points past him, and the bar stood still for as long as it stayed. It fails (a script error, which the gate counts)
-- when:
--   * switch on: a rinse is not over in MOST seconds under a finger resting on the side of his face or just beside him
--   * the same on a cat with the longer wash (washThorough), in MOST_LONG seconds
--   * switch off: no such rinse stands still (the stall is then not what this scene measures)
--   * a hand that sweeps over him and off his sides rinses slower with the switch on than off, or quicker than a hand
--     that stays on him: its water now runs on beside him, which saves about a fifth, and never more than that
--   * switch on: the shower is behind him, or its water ends where he covers it, for more than HIDDEN of a rinse under a
--     finger beside him (it glides to its place, so a moment as he turns is let go)
-- Built from ThoroughWash.luau. Nothing is drawn, and one size: a rinse is the same work at each.
local h = ...

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local UIShim = h.UIShim
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local ScrubController = UIShim.require(CLIENT .. "Controllers.ScrubController")
local WashView = UIShim.require(CLIENT .. "Spa.WashView")
local LiveFlags = UIShim.require("ReplicatedStorage.Shared.LiveFlags")
local ToolOnCat = UIShim.require(CLIENT .. "Spa.ToolOnCat")
local Moments = UIShim.require("ReplicatedStorage.Shared.Moments")
local Remotes = UIShim.require("ReplicatedStorage.Shared.Remotes")

local FRAME = 1 / 20
-- the wash's switches as dev and live have them (washView is off: the gate has no stand-in for its camera)
local FLAGS = {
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
	"faceFront",
	"washMeter",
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
	"toolsBoard",
	"toolLevels",
	"brushHold",
	"firstLoud",
	"dirtLevels",
}

local function fail(what)
	error("rinseRest: " .. what, 0)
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

local hand = { at = Vector3.zero }
do
	local press = {
		UserInputType = Enum.UserInputType.Touch,
		KeyCode = Enum.KeyCode.Unknown,
		Position = Vector3.zero,
	}
	function hand.move(x, y)
		hand.at = Vector3.new(x, y, 0)
		press.Position = hand.at
		UIShim.fire(UIS.InputChanged, press, false)
	end
	function hand.down(x, y)
		hand.at = Vector3.new(x, y, 0)
		press.Position = hand.at
		-- in the close-up, which the gate has not, a press beside the cat counts too (scrubReach)
		local active = WashView.active
		WashView.active = function()
			return true
		end
		UIShim.fire(UIS.InputBegan, press, false)
		WashView.active = active
	end
	function hand.up()
		UIShim.fire(UIS.InputEnded, press, false)
	end
end

local function frame(cat)
	local box, size = cat:GetBoundingBox()
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 50
	local from = cat:GetPivot().LookVector * (size.Magnitude * 1.3 + 2) + Vector3.new(0, 1, 0)
	camera.CFrame = CFrame.lookAt(box.Position + from, box.Position)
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
		if workspace.CurrentCamera.ViewportSize.X ~= 844 then
			return
		end
		h.flag("washView", false)
		if LiveFlags.isOn("washView") then
			return -- dev's switch state, whose wash camera the gate has no stand-in for
		end
		for _, flag in FLAGS do
			h.flag(flag, true)
		end
		UIShim.setProjecting(true)
		local realFrame = workspace.CurrentCamera.CFrame
		if not started then
			started = true
			remotes()
			task.spawn(ScrubController.Start)
		end
		h.flag("scrubPrototype", true)
		advance(4)
		local ok, why = false, "the scene stopped part way, waiting for something"
		task.spawn(function()
			ok, why = pcall(body)
		end)
		hand.up()
		h.flag("scrubPrototype", false)
		advance(4)
		workspace.CurrentCamera.CFrame = realFrame
		UIShim.setProjecting(false)
		if not ok then
			error(why, 0)
		end
	end
end

-- One rinse: a circling hand does the scrub and the foam, then `rinse` moves the finger. Its seconds, or nil when it is
-- not over in MOST, or MOST_LONG on a cat with the longer wash (`long`).
local MOST, MOST_LONG = 6, 40
local catId = 5210
local function rinsed(kind, dirt, rinse, long)
	catId += 1
	hand.up()
	UIShim.fire(
		Remotes.event("CatReady").OnClientEvent,
		catId,
		kind,
		{ "smell" },
		{},
		nil,
		5,
		dirt,
		true,
		long == true
	)
	advance(4)
	local cat = catModel()
	if cat == nil then
		fail(`no cat model for {kind} in the tub`)
	end
	frame(cat)
	local x1, y1, x2, y2, stud = rect(cat)
	hand.down((x1 + x2) / 2, (y1 + y2) / 2)
	local t, took = 0, 0
	while ScrubController.stage() ~= "clean" do
		local _, step = ScrubController.meter()
		t += FRAME
		if step == "rinse" then
			took += FRAME
			if took > (if long then MOST_LONG else MOST) then
				return nil
			end
			rinse(took, x1, y1, x2, y2)
		else
			local wide = 0.45 * stud
			hand.move(
				(x1 + x2) / 2 + math.sin(t * 8) * wide,
				(y1 + y2) / 2 + math.cos(t * 8) * wide
			)
			if t > 60 then
				fail(`{kind}: still at {step} after a minute`)
			end
		end
		advance()
	end
	hand.up()
	return took
end

-- A finger that rests at this share of his box as he faces the camera, give or take a pixel.
local function rest(x, y)
	return function(t, x1, y1, x2, y2)
		hand.move(
			x1 + (x2 - x1) * x + math.sin(t * 8) * 1.5,
			y1 + (y2 - y1) * y + math.cos(t * 8) * 1.5
		)
	end
end

-- Whether he covers `point` from the camera.
local function covered(cat, point)
	local eye = workspace.CurrentCamera.CFrame.Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { cat }
	local to = point - eye
	return workspace:Raycast(eye, to * (1 - 0.1 / to.Magnitude), params) ~= nil
end

-- The share of a rinse under a finger held at this spot in which he covers the shower, and in which he covers the end
-- of its water. `still`: the finger sends nothing once it is there.
local HIDDEN = 0.1
local SEED = 5210
local function hidden(kind, dirt, x, y, long, still)
	local hold, water = rest(x, y), nil
	local seen, tool, wet, placed = 0, 0, 0, false
	local spray = Moments.RinseSpray:Connect(function(_, point)
		water = point
	end)
	local took = rinsed(kind, dirt, function(...)
		if not (still and placed) then
			placed = true
			hold(...)
		end
		local nozzle, cat = ToolOnCat.nozzle(), catModel()
		if nozzle and water and cat then
			seen += 1
			tool += if covered(cat, nozzle.Position) then 1 else 0
			wet += if covered(cat, water) then 1 else 0
		end
	end, long)
	spray:Disconnect()
	if took == nil or seen == 0 then
		fail(
			`{kind} at {x}, {y}: {if took then "no shower was shown" else "the rinse was not over"}`
		)
	end
	return tool / seen, wet / seen
end

local function sweep(t, x1, y1, x2, y2)
	local across = math.abs(t * 1.4 % 2 - 1)
	local down = math.abs(t * 0.3 % 2 - 1)
	hand.move(x1 + (x2 - x1) * (0.15 + 0.7 * across), y1 + (y2 - y1) * (0.8 - 0.6 * down))
end

local CATS = { { "Cotton", 3 }, { "Muffin", 2 } }
-- the side of his face twice, then beside him from the start
local SPOTS = { { 0.62, 0.3 }, { 0.62, 0.45 }, { 0.8, 0.45 } }

local function stuck()
	local out = {}
	for _, cat in CATS do
		for _, spot in SPOTS do
			if rinsed(cat[1], cat[2], rest(spot[1], spot[2])) == nil then
				table.insert(out, `{cat[1]} at {spot[1]}, {spot[2]}`)
			end
		end
	end
	return out
end

return {
	scenes = {
		{
			"RinseRestOn",
			staged(function()
				h.flag("rinseRest", true)
				local out = stuck()
				if #out > 0 then
					fail(
						`the rinse was not over after {MOST} s under a resting finger ({table.concat(
							out,
							"; "
						)})`
					)
				end
			end),
		},
		{
			"RinseRestLong",
			staged(function()
				h.flag("rinseRest", true)
				h.flag("washThorough", true)
				for _, cat in CATS do
					if rinsed(cat[1], cat[2], rest(0.62, 0.3), true) == nil then
						fail(
							`the longer rinse of {cat[1]} was not over after {MOST_LONG} s under a resting finger`
						)
					end
				end
				h.flag("washThorough", false)
			end),
		},
		{
			"RinseRestSeen",
			staged(function()
				h.flag("rinseRest", true)
				for _, flag in { "washTool", "toolOnCat", "showerAim", "showerGlide" } do
					h.flag(flag, true)
				end
				local out = {}
				-- the finger beside him from the start, on one cat for each length of wash
				local spot = SPOTS[3]
				for index, cat in CATS do
					local long = index == 2
					h.flag("washThorough", long)
					for _, still in { false, true } do
						math.randomseed(SEED + index) -- the foam lies at random
						local tool, wet = hidden(cat[1], cat[2], spot[1], spot[2], long, still)
						if tool > HIDDEN or wet > HIDDEN then
							table.insert(
								out,
								`{cat[1]}{if still then ", still" else ""}: {math.round(tool * 100)}% and {math.round(
									wet * 100
								)}%`
							)
						end
					end
				end
				h.flag("washThorough", false)
				if #out > 0 then
					fail(
						`he covered the shower or the end of its water ({table.concat(out, "; ")})`
					)
				end
			end),
		},
		{
			"RinseRestOff",
			staged(function()
				h.flag("rinseRest", false)
				if #stuck() == 0 then
					fail("with the switch off no rinse stood still")
				end
			end),
		},
		{
			"RinseRestSweep",
			staged(function()
				-- the foam lies at random, so each hand gets the same foam
				local function total(on, hand)
					h.flag("rinseRest", on)
					local sum = 0
					for index, cat in CATS do
						math.randomseed(5210 + index)
						sum += rinsed(cat[1], cat[2], hand) or fail(
							`a hand on him never rinsed {cat[1]}`
						)
					end
					return sum
				end
				local before, after = total(false, sweep), total(true, sweep)
				local still = total(true, rest(0.5, 0.5))
				if after > before * 1.05 or after < still * 0.85 then
					fail(
						`a sweeping hand took {before} s without the switch and {after} s with it, a still one {still} s`
					)
				end
			end),
		},
	},
}
