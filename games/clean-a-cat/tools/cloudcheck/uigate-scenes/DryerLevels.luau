--!nocheck
-- DryerLevels (issue 4729, switch dryerLevels; Derek 2026-12-27: "add upgrades to make blow dryer faster").
-- DryerLevelsWash: the real ScrubController washes a real cat to the blow dry, once a level, with one press held on
-- him. It fails (a script error, which the gate counts) when a level's dry takes more or less than its seconds, when
-- the dryer beside him is not that level's model, or when a level owned still counts with the switch off. It also
-- fails when the dryer stays after the wash ends in the dry: given up, or the spa taken away (issue 5101). It draws
-- nothing. DryerLevelsTools: the Tools tab of a player with the level 2 dryer, its row scrolled into view.
local h = ...

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local UIShim = h.UIShim
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local player = game:GetService("Players").LocalPlayer
local Remotes = UIShim.require("ReplicatedStorage.Shared.Remotes")
local LiveFlags = UIShim.require("ReplicatedStorage.Shared.LiveFlags")

local FRAME = 1 / 20
local FLAGS = {
	"washMeter",
	"handDryer",
	"dryHold",
	"drySlow",
	"dryOwn",
	"toolsBoard",
	"toolLevels",
	"dryerLevels",
}
-- owned ids, the switch, the seconds the dry takes, the dryer's model
local LEVELS = {
	{ {}, true, 3.5, "CleanACat_Tool_Dryer" },
	{ { "DryerL2" }, true, 2.5, "CleanACat_Tool_DryerTurbo" },
	{ { "DryerL2", "DryerL3" }, true, 1.6, "CleanACat_Tool_DryerGolden" },
	{ { "DryerL2", "DryerL3" }, false, 3.5, "CleanACat_Tool_Dryer" },
}

local function fail(what)
	error("dryerLevels: " .. what, 0)
end

local function advance(frames)
	UIShim.advance(FRAME * (frames or 1), FRAME)
end

local function own(ids)
	for _, id in { "DryerL2", "DryerL3" } do
		player:SetAttribute("Tool_" .. id, if table.find(ids, id) then true else nil)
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

local function dryers()
	local names = {}
	for _, child in workspace:GetChildren() do
		if child:IsA("Model") and string.find(child.Name, "^CleanACat_Tool_Dryer") then
			table.insert(names, child.Name)
		end
	end
	return table.concat(names, ",")
end

local catId = 4729
-- A cat washed up to the dry, the dryer waiting beside him.
local function toDry(ScrubController, label)
	catId += 1
	UIShim.fire(Remotes.event("CatReady").OnClientEvent, catId, "Tabby", {}, {}, nil, 5, 1, false)
	advance(4)
	local cat = catModel()
	if cat == nil then
		fail(`{label}: no cat in the tub`)
	end
	local box, size = cat:GetBoundingBox()
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 50
	local from = cat:GetPivot().LookVector * (size.Magnitude * 1.3 + 2) + Vector3.new(0, 1, 0)
	camera.CFrame = CFrame.lookAt(box.Position + from, box.Position)
	-- the steps before the dry, finished the way Studio's test runs finish them; none once he is brushed, as the next
	-- one would finish the dry itself
	for turn = 1, 400 do
		if select(2, ScrubController.meter()) == "dry" then
			break
		end
		if turn % 10 == 1 and ScrubController.stage() ~= "fluffed" then
			workspace:SetAttribute(
				"CleanACat_TestStep",
				(workspace:GetAttribute("CleanACat_TestStep") or 0) + 1
			)
		end
		advance()
	end
	if select(2, ScrubController.meter()) ~= "dry" then
		fail(`{label}: the dry never came (stage {ScrubController.stage()})`)
	end
	return camera, box
end

local function dryOnce(ScrubController, level)
	local owned, on, seconds, model = level[1], level[2], level[3], level[4]
	local label = `{#owned} upgrades, switch {on}`
	own(owned)
	h.flag("dryerLevels", on)
	local camera, box = toDry(ScrubController, label)
	if dryers() ~= model then
		fail(`{label}: the dryer beside him is "{dryers()}", not {model}`)
	end
	advance(20)
	if ScrubController.meter() ~= 0 then
		fail(`{label}: the bar filled with no press`)
	end
	local at = camera:WorldToScreenPoint(box.Position)
	local press = {
		UserInputType = Enum.UserInputType.Touch,
		KeyCode = Enum.KeyCode.Unknown,
		Position = Vector3.new(at.X, at.Y, 0),
	}
	UIShim.fire(UIS.InputBegan, press, false)
	local took = nil
	for frame = 1, 200 do
		advance()
		if dryers() == "" then -- the dryer goes the moment he is dry
			took = frame * FRAME
			break
		end
	end
	UIShim.fire(UIS.InputEnded, press, false)
	if took == nil or math.abs(took - seconds) > 2 * FRAME + 1e-6 then
		fail(`{label}: the dry took {took} s, not {seconds}`)
	end
	print(`dryerLevels: {label}: dry in {took} s with {model}`)
end

-- (issue 5101) The wash ends in the dry, by `leave`: the dryer goes with the cat.
local function dryerGoes(ScrubController, label, leave)
	toDry(ScrubController, label)
	if dryers() == "" then
		fail(`{label}: no dryer beside him`)
	end
	leave()
	advance(4)
	if dryers() ~= "" then
		fail(`{label}: the dryer stayed over the tub`)
	end
end

local function wash()
	h.flag("washView", false)
	if workspace.CurrentCamera.ViewportSize.X ~= 844 or LiveFlags.isOn("washView") then
		return -- one size is enough; dev's switch state has a wash camera the gate has no stand-in for
	end
	local ScrubController = UIShim.require(CLIENT .. "Controllers.ScrubController")
	for _, flag in FLAGS do
		h.flag(flag, true)
	end
	UIShim.setProjecting(true)
	local frame = workspace.CurrentCamera.CFrame
	remotes()
	task.spawn(ScrubController.Start) -- never waited for: a wait in it would stop the scene unseen
	-- the controller takes the test's step skips only in Studio, and looks once, as it starts
	local studio = UIShim.classMethods.IsStudio
	local real = studio.fn
	studio.fn = function()
		return true
	end
	h.flag("scrubPrototype", true)
	advance(4)
	studio.fn = real
	local ok, why = false, "the scene stopped part way, waiting for something"
	task.spawn(function()
		ok, why = pcall(function()
			for _, level in LEVELS do
				dryOnce(ScrubController, level)
			end
			dryerGoes(ScrubController, "given up", function()
				UIShim.fire(Remotes.event("CatGaveUp").OnClientEvent, catId)
			end)
			dryerGoes(ScrubController, "spa taken away", function()
				h.flag("scrubPrototype", false)
			end)
		end)
	end)
	h.flag("scrubPrototype", false)
	advance(4)
	own({})
	workspace.CurrentCamera.CFrame = frame
	UIShim.setProjecting(false)
	if not ok then
		error(why, 0)
	end
end

local ROWS = {
	"buildWindow",
	"buildTabs",
	"buildTabPics",
	"buildRead",
	"buildPrice",
	"buildBits",
	"builds",
	"builtGone",
	"bigBuild",
	"toolsBoard",
	"toolLevels",
	"toolRows",
	"toolsMaxed",
	"toolSteep",
	"washPace",
	"dryHold",
	"dryerLevels",
	"menuIcons",
}

local function tools()
	for _, name in ROWS do
		h.flag(name, true)
	end
	local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	UIShim.require(CLIENT .. "UI.BuildWindow").choose("Upgrades")
	h.UI.setBuildOld(nil)
	h.UI.setCoins(25000)
	h.UI.setBuild(
		BuildViewRules.builds({}, {}, 25000, LiveFlags.isOn),
		BuildViewRules.upgrades(LiveFlags.isOn, function(id)
			return id == "DryerL2" or id == "BubbleSoap"
		end, nil)
	)
	h.UI.open("Build")
	local row = player:FindFirstChildOfClass("PlayerGui"):FindFirstChild("tool_DryerL3", true)
	local list = row and row:FindFirstAncestorWhichIsA("ScrollingFrame")
	if list == nil then
		fail("no Blow Dryer row in the Tools tab")
	end
	-- to the dryer's own row, not the end: other tools have rows below it
	advance(1)
	list.CanvasPosition =
		Vector2.new(0, row.AbsolutePosition.Y - list.AbsolutePosition.Y + list.CanvasPosition.Y)
end

return {
	scenes = {
		{ "DryerLevelsWash", wash },
		{ "DryerLevelsTools", tools },
	},
	close = function()
		for _, list in { FLAGS, ROWS } do
			for _, name in list do
				h.flag(name, false)
			end
		end
	end,
}
