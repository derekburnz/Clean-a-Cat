--!nocheck
-- IntroWait (issue 5062, switch introWait): a brand new player's join, played by the game's own loading screen and
-- OpeningController, with the game's loading (game:IsLoaded()) finished at a time the scene picks. Each fails (a script
-- error) on a miss.
--   IntroWaitLate    loaded 8 s in: the loading screen covers the still street until then; "Walk to the box" and
--                    box_landed come only once the box is down and the camera is back
--   IntroWaitNever   never loaded: the loading screen still goes at its limit, and no tip points at a box that is not there
--   IntroWaitSaveIn  the save is in before the client starts and the game is not loaded: the loading screen shows too
--   IntroWaitSkip    Skip while it waits for the game: the screen goes at once and stays away, and the tip still waits
--   IntroWaitQuick   loaded at once: the loading screen, the box and the camera are no later than without the switch,
--                    and a tap on the box before the camera is back still reports box_landed ahead of the opening
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local LoadWholeRules = h.UIShim.require(SHARED .. "LoadWholeRules")
local Remotes = h.UIShim.require(SHARED .. "Remotes")
local SudsRules = h.UIShim.require(SHARED .. "SudsRules")
local TipLine = h.UIShim.require(CLIENT .. "UI.HUD.TipLine")
local player = game:GetService("Players").LocalPlayer

local STEP = 0.05
local SCENE = "CleanACat_OpeningScene"
local QUICK = { landed = 4.65, back = 6 } -- seconds from the scene's start without the switch, and a frame or two over
local realEvent = nil
local feet = nil -- the player's character while a scene runs, and the one from before
local loadedNow = false
local told = {} -- { name, at }
local began = 0
local truckAt = 0 -- when the opening started

local function since()
	return h.UIShim.now() - began
end

local function need(name)
	return h.UIShim.require(CLIENT .. name)
end

local function screenUp()
	return player:FindFirstChildOfClass("PlayerGui"):FindFirstChild("LoadingScreenFront") ~= nil
end

-- The closed box is down: it can be opened.
local function openPrompt()
	local scene = workspace:FindFirstChild(SCENE)
	for _, item in if scene then scene:GetDescendants() else {} do
		if item:IsA("ProximityPrompt") and item.ActionText == "Open!" then
			return item
		end
	end
	return nil
end

local function saidAt(name)
	for index, one in told do
		if one.name == name then
			return one.at, index
		end
	end
	return nil
end

-- Plays until `seconds` after the join began, and notes when each thing first happened.
local function play(seconds, seen)
	while since() < seconds do
		h.UIShim.advance(STEP)
		local at = since()
		local now = {
			gone = not screenUp(),
			landed = openPrompt() ~= nil,
			back = seen.landed ~= nil
				and workspace.CurrentCamera.CameraType == Enum.CameraType.Custom,
			tip = TipLine.shown() ~= nil,
		}
		for name, is in now do
			if is and seen[name] == nil then
				seen[name] = at
			end
		end
	end
	seen.said = saidAt("box_landed")
	return seen
end

local function finish()
	if realEvent == nil then
		return -- no scene of this file ran
	end
	player:SetAttribute(SudsRules.BOX_ATTRIBUTE, nil)
	h.UIShim.advance(0.5)
	h.UI.setTip(nil)
	h.UI.showLoading(nil)
	rawset(Remotes, "event", realEvent)
	realEvent = nil
	rawset(game, "IsLoaded", nil)
	game:GetService("ContentProvider").RequestQueueSize = nil
	need("UI.JoinReady").reset()
	player:SetAttribute("Visits", 1)
	player.Character = feet.was
	feet.model:Destroy()
	feet = nil
end

-- A first join up to the server's sends. `saveFirst`: the save is in before the client's scripts look.
local function join(saveFirst)
	finish()
	h.hud(true)
	for _, name in
		{
			"openingBox",
			"sudsWash",
			"boxTip",
			"boxPoint",
			"introFollow",
			"tubNoPill",
			"boxWalkOpen",
			"loadingScreen",
			"skipClean",
			"skipNow",
			"saveWait",
			"joinFast",
			"loadWhole",
			"introWait",
			TipLine.FLAG,
		}
	do
		h.flag(name, true)
	end
	h.UIShim.eventNames.MouseClick = true
	game:GetService("ContentProvider").RequestQueueSize = 40 -- the street's downloads: never what the screen waits for
	loadedNow = false
	rawset(game, "IsLoaded", function()
		return loadedNow
	end)
	told = {}
	realEvent = Remotes.event
	rawset(Remotes, "event", function(name)
		return {
			FireServer = function(_, step)
				table.insert(
					told,
					{ name = if name == "ReportStep" then step else name, at = since() }
				)
			end,
			OnClientEvent = {
				Connect = function()
					return { Disconnect = function() end }
				end,
			},
		}
	end)
	local model = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.CFrame = CFrame.new(0, 3, 0)
	root.Parent = model
	model.PrimaryPart = root
	model.Parent = workspace
	feet = { model = model, was = player.Character }
	player.Character = model
	need("UI.JoinReady").reset()
	player:SetAttribute("Visits", if saveFirst then 1 else nil)
	began = h.UIShim.now()
	need("UI.LoadingScreen").again(player:FindFirstChildOfClass("PlayerGui"))
	h.UIShim.advance(STEP)
	if saveFirst and not screenUp() then
		error("introWait: no loading screen for a first join whose save was in first", 0)
	end
	player:SetAttribute("Visits", 1)
	truckAt = since()
	player:SetAttribute(SudsRules.BOX_ATTRIBUTE, true)
	h.UIShim.advance(STEP)
	if workspace:FindFirstChild(SCENE) == nil then
		-- no scene file before this one started the controller (BoxWalk does): twice would play everything twice
		local controller = need("Controllers.OpeningController")
		truckAt = since()
		controller.Init({})
		controller.Start()
		h.UIShim.advance(STEP)
	end
	need("UI.JoinReady").started()
	need("UI.JoinReady").sent()
end

local function expect(ok, say, seen)
	if not ok then
		local list = {}
		for _, name in { "gone", "landed", "back", "tip", "said" } do
			table.insert(
				list,
				`{name} {if seen[name] then string.format("%.2f", seen[name]) else "never"}`
			)
		end
		error(`introWait: {say} ({table.concat(list, ", ")})`, 0)
	end
end

local function boxFirst(seen)
	expect(seen.landed and seen.back, "the box never landed", seen)
	expect(
		seen.tip and seen.tip >= seen.landed and seen.tip >= seen.back - STEP,
		"the tip shows before the box is down and the camera is back",
		seen
	)
	expect(
		seen.said and seen.said >= seen.landed - STEP and seen.said >= seen.back - 2 * STEP,
		"box_landed is reported before the box is down and the camera is back",
		seen
	)
	expect(seen.tip - seen.back <= 0.3, "the tip is late", seen)
end

return {
	scenes = {
		{
			"IntroWaitLate",
			function()
				join(false)
				local seen = play(8, {})
				loadedNow = true
				play(16, seen)
				expect(seen.gone and seen.gone >= 8, "the loading screen left a still street", seen)
				expect(seen.gone <= 9, "the loading screen stays after the truck can drive", seen)
				boxFirst(seen)
			end,
		},
		{
			"IntroWaitNever",
			function()
				join(false)
				local seen = play(LoadWholeRules.FIRST_MOST + 3, {})
				expect(seen.gone, "a game that never loads keeps the loading screen up", seen)
				expect(not seen.tip and not seen.said, "a tip or report with no box there", seen)
			end,
		},
		{
			"IntroWaitSaveIn",
			function()
				join(true)
				local seen = play(4, {})
				loadedNow = true
				play(12, seen)
				expect(seen.gone and seen.gone >= 4, "the loading screen left a still street", seen)
				expect(seen.gone <= 5, "the loading screen stays after the truck can drive", seen)
				boxFirst(seen)
			end,
		},
		{
			"IntroWaitSkip",
			function()
				join(false)
				local seen = play(2, {})
				expect(not seen.gone, "the loading screen left a still street", seen)
				local front =
					player:FindFirstChildOfClass("PlayerGui"):FindFirstChild("LoadingScreenFront")
				h.UIShim.fire(h.UIShim.eventOf(front:FindFirstChild("Skip", true), "Activated"))
				h.UIShim.advance(1 / 60)
				expect(not screenUp(), "Skip leaves the loading screen up while it waits", seen)
				play(4, seen)
				expect(not screenUp(), "the loading screen came back after Skip", seen)
				loadedNow = true
				play(12, seen)
				boxFirst(seen)
			end,
		},
		{
			"IntroWaitQuick",
			function()
				join(false)
				loadedNow = true
				local seen = play(8, {})
				expect(
					seen.gone and seen.gone <= 1.1,
					"a loaded game waits longer than before",
					seen
				)
				boxFirst(seen)
				expect(
					seen.landed - truckAt <= QUICK.landed and seen.back - truckAt <= QUICK.back,
					"the box or the camera is later than before",
					seen
				)
				join(false)
				loadedNow = true
				play(4.9, {})
				local prompt = openPrompt()
				if prompt == nil or saidAt("box_landed") then
					error("introWait: no box to tap before the camera is back", 0)
				end
				h.UIShim.fire(h.UIShim.eventOf(prompt, "Triggered"), player)
				local _, landed = saidAt("box_landed")
				local _, asked = saidAt("RequestOpenBox")
				if landed == nil or asked == nil or landed > asked then
					error("introWait: a box tapped early never counts as landed", 0)
				end
				h.UIShim.advance(3)
			end,
		},
	},
	close = finish,
}
