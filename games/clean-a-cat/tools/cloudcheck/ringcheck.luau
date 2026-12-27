-- ringcheck.luau (issue 3593), run by ringcheck.mjs after the UI gate's setup with dev's switches. Places the town
-- square with the server's TownMapService, starts WalkUpController and the controllers its stations open, then:
--   for every ring it draws: stand far away, step into the ring's middle (a window must open), step out far again
--   (that window must close); once before and once after the free pet gift is claimed;
--   for every station that still shows a hand prompt: press it, then walk away (a window it opened must close);
--   with ringBack on, every ring of a stand that steps back keeps its inner rim off the tan road round the fountain
--   (TownPropRules.ROAD_EDGE studs out or more; issue 3600: the free pet stand stepped back with a full size ring).
--   the Spa button in town (homeFar): shown far out, also with a cat waiting at the counter, hidden with one in the arms;
--   with teleportSpa, the button and the stands' names go at once when a menu opens and come back when it closes;
--   with homeGone (issue 4763), no button at all, near or far, and the map's own trip home still asks the server.
-- Prints one line per finding: "RING <key>", "CHECK <key>" and "FAIL <key> <what>", key = <station>:<state>:<step>.
local h, UIShim = ...
local UI = h.UI
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer

local need = function(path: string): any
	return UIShim.require(path)
end
local SpaLayout = need("ReplicatedStorage.Shared.SpaLayout")
local LiveFlags = need("ReplicatedStorage.Shared.LiveFlags")
local TownPropRules = need("ReplicatedStorage.Shared.TownPropRules")
local WalkUpRules = need("ReplicatedStorage.Shared.WalkUpRules")
local GiftRules = need("ReplicatedStorage.Shared.GiftRules")
local CarryRules = need("ReplicatedStorage.Shared.CarryRules")
local OutdoorWalkRules = need("ReplicatedStorage.Shared.OutdoorWalkRules")
local StandRing = need("StarterPlayer.StarterPlayerScripts.Client.UI.StandRing")

local lines: { string } = {}
local function out(s: string)
	table.insert(lines, s)
	OUT = table.concat(lines, "\n") -- so a run that stops part way still shows how far it got
end

-- the town square, as PlotService places it on the ring
local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
if plots == nil then
	plots = Instance.new("Folder")
	plots.Name = SpaLayout.PLOTS_FOLDER
	plots.Parent = Workspace
end
local area = ReplicatedStorage:WaitForChild("Assets"):FindFirstChild("CleanACat_Area_TownRing")
assert(area, "ReplicatedStorage.Assets.CleanACat_Area_TownRing is missing")
local town = area:Clone()
town.Name = SpaLayout.RING_NAME
town.Parent = plots
ReplicatedStorage:SetAttribute(SpaLayout.RING_ATTRIBUTE, true)

-- the stations, placed by the server's own code (the same props, switches and spots as a live server)
local TownMapService = need("ServerScriptService.Server.Services.TownMapService")
local okStart, whyStart = pcall(function()
	TownMapService.Init({})
	TownMapService.Start()
end)
if not okStart then
	out(`NOTE TownMapService.Start: {whyStart}`)
end
ReplicatedStorage:SetAttribute(SpaLayout.RING_ATTRIBUTE, false)
UIShim.advance(0.1)
ReplicatedStorage:SetAttribute(SpaLayout.RING_ATTRIBUTE, true)
UIShim.advance(0.5)
local stations = town:FindFirstChild(TownPropRules.FOLDER)
assert(stations and #stations:GetChildren() > 0, "TownMapService placed no station on the square")

-- a character standing far from every ring
local STEP = 0.6 -- seconds after each step: six of WalkUpController's looks
local FAR = Vector3.new(4000, 3, 4000)
local character = Instance.new("Model")
character.Name = player.Name
local root = Instance.new("Part")
root.Name = "HumanoidRootPart"
root.Anchored = true
root.Size = Vector3.new(2, 2, 1)
root.CFrame = CFrame.new(FAR)
root.Parent = character
character.PrimaryPart = root
character.Parent = Workspace
player.Character = character

-- a mid-game player in a running spa: tutorial over, the next customer's cat waiting at the door (issue 3309)
player:SetAttribute(OutdoorWalkRules.ATTRIBUTE, true)
player:SetAttribute(CarryRules.ATTRIBUTE, "door")
player:SetAttribute(GiftRules.LIT_ATTRIBUTE, true)
player:SetAttribute(GiftRules.CLAIMED_ATTRIBUTE, false)

-- every remote, as the server's NetService makes them, so no controller waits forever for one
do
	local Remotes = need("ReplicatedStorage.Shared.Remotes")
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

-- the controllers WalkUpController's stations open, then WalkUpController itself
local CONTROLLERS = "StarterPlayer.StarterPlayerScripts.Client.Controllers."
local all: { [string]: any } = {}
local names = {
	"TownStallController",
	"GiftController",
	"GiftCardController",
	"FeedbackStandController",
	"AdventController",
	"BoardController",
	"WalkUpController",
}
for _, name in names do
	local ok, mod = pcall(need, CONTROLLERS .. name)
	if ok then
		all[name] = mod
	else
		out(`NOTE require {name}: {mod}`)
	end
end
for _, name in names do
	local mod = all[name]
	if mod and mod.Init then
		local ok, why = pcall(mod.Init, all)
		if not ok then
			out(`NOTE {name}.Init: {why}`)
		end
	end
end
for _, name in names do
	local mod = all[name]
	if mod and mod.Start then
		local ok, why = pcall(mod.Start)
		if not ok then
			out(`NOTE {name}.Start: {why}`)
		end
	end
end
assert(all.WalkUpController, "WalkUpController did not load")
-- past the stands' settle time, with time for the slow passes to draw every ring
UIShim.advance(WalkUpRules.SETTLE_SECONDS, 1) -- long frames: only time passes here
UIShim.advance(2, WalkUpRules.LOOK_SECONDS)

local function openWindows(): { string }
	local t = {}
	for _, n in UI.windowNames() do
		if UI.isOpen(n) then
			table.insert(t, n)
		end
	end
	return t
end
local function moveTo(at: Vector3, seconds: number)
	root.CFrame = CFrame.new(at.X, at.Y + 3, at.Z)
	UIShim.advance(seconds, WalkUpRules.LOOK_SECONDS) -- one frame a look
end
local function clean()
	moveTo(FAR, STEP)
	UI.closeAll()
	UIShim.advance(0.2)
end

local function rings(): { { station: string, middle: Vector3, radius: number, asset: string? } }
	local found = {}
	for _, model in stations:GetChildren() do
		local ring = model:FindFirstChild(StandRing.NAME)
		local floor = if ring then ring:FindFirstChild("Floor") else nil
		if floor and floor:IsA("BasePart") then
			local station = string.sub(model.Name, #TownPropRules.NAME_PREFIX + 1)
			local asset = model:GetAttribute(TownPropRules.ASSET_ATTRIBUTE)
			table.insert(found, {
				station = station,
				middle = floor.Position,
				radius = floor.Size.Y / 2,
				asset = if type(asset) == "string" then asset else nil,
			})
		end
	end
	table.sort(found, function(a, b)
		return a.station < b.station
	end)
	return found
end

-- the fountain: halfway between the two spots across it (TownPropRules.ACROSS), as TownPropRules.spotFrame finds it
local function fountain(): Vector3?
	local found: { Vector3 } = {}
	for _, name in TownPropRules.ACROSS do
		local spot = town:FindFirstChild(TownPropRules.SPOT_PREFIX .. name, true)
		if spot and spot:IsA("Attachment") then
			table.insert(found, (spot :: Attachment).WorldPosition)
		end
	end
	return if #found == 2 then (found[1] + found[2]) / 2 else nil
end
local backOn = LiveFlags.isOn(TownPropRules.LAYOUT_FLAG)
	and LiveFlags.isOn(TownPropRules.FRONT_FLAG)
	and LiveFlags.isOn(TownPropRules.BACK_FLAG)

local function walkRings(state: string)
	local centre = fountain()
	for _, ring in rings() do
		local key = `{ring.station}:{state}`
		out(`RING {key} r={string.format("%.1f", ring.radius)}`)
		if
			state == "new"
			and backOn
			and centre
			and TownPropRules.stepsBack(ring.station, ring.asset)
		then
			local flat = Vector3.new(ring.middle.X - centre.X, 0, ring.middle.Z - centre.Z)
			local inner = flat.Magnitude - ring.radius
			out(`CHECK {key}:road`)
			if inner < TownPropRules.ROAD_EDGE - 0.05 then
				out(
					`FAIL {key}:road the ring's inner rim is {string.format("%.1f", inner)} studs from the fountain, on the tan road (wants {TownPropRules.ROAD_EDGE})`
				)
			end
		end
		clean()
		moveTo(ring.middle, STEP)
		local opened = openWindows()
		out(`CHECK {key}:open`)
		if #opened == 0 then
			out(`FAIL {key}:open stepping into the ring's middle opened no window`)
		else
			out(`NOTE {key} opened {table.concat(opened, "+")}`)
		end
		moveTo(FAR, STEP)
		local left = openWindows()
		out(`CHECK {key}:close`)
		if #opened > 0 and #left > 0 then
			out(`FAIL {key}:close {table.concat(left, "+")} stayed open after walking off the ring`)
		end
	end
end

-- 1. before the free pet gift is claimed
walkRings("new")
-- 2. after it is claimed (issue 3592: the free pet ring must still open its card)
player:SetAttribute(GiftRules.CLAIMED_ATTRIBUTE, true)
UIShim.advance(1.5)
walkRings("claimed")

-- 3. hand prompts a station still shows (a station with no ring): press, then walk away
clean()
for _, model in stations:GetChildren() do
	local station = string.sub(model.Name, #TownPropRules.NAME_PREFIX + 1)
	for _, item in model:GetDescendants() do
		if not item:IsA("ProximityPrompt") or not (item :: ProximityPrompt).Enabled then
			continue
		end
		local prompt = item :: ProximityPrompt
		local holder = prompt.Parent
		local at = if holder and holder:IsA("BasePart")
			then (holder :: BasePart).Position
			elseif holder and holder:IsA("Attachment") then (holder :: Attachment).WorldPosition
			else model:GetPivot().Position
		local key = `{station}:prompt:{prompt.Name}`
		clean()
		moveTo(at + model:GetPivot().LookVector * 4, 0.5)
		local before = #openWindows()
		UIShim.fire(UIShim.eventOf(prompt, "Triggered"), player)
		UIShim.advance(1)
		local opened = openWindows()
		if #opened == 0 or #opened == before then
			out(`NOTE {key} opened no window (no ring either: a look-only station)`)
			continue
		end
		out(`NOTE {key} opened {table.concat(opened, "+")}`)
		moveTo(FAR, STEP)
		local left = openWindows()
		out(`CHECK {key}:close`)
		if #left > 0 then
			out(
				`FAIL {key}:close {table.concat(left, "+")} stayed open after walking away from the station`
			)
		end
	end
end

-- 4. the Spa button in town (homeFar, issue 3885): the real TownMapController, far from the player's own plot. It shows
-- with a customer's cat waiting at the counter, goes with a cat in the arms, and goes back at the spa.
clean()
do
	local TownMapRules = need("ReplicatedStorage.Shared.TownMapRules")
	local plot = Instance.new("Model")
	plot.Name = "Plot1"
	local floor = Instance.new("Part")
	floor.Anchored = true
	floor.Size = Vector3.new(56, 1, 70)
	floor.CFrame = SpaLayout.slotFrame(1)
	floor.Parent = plot
	plot.Parent = plots
	player:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, 1)
	local mod = need(CONTROLLERS .. "TownMapController")
	mod.Init(all)
	mod.Start()
	local home = floor.Position
	local far = home + Vector3.new(0, 0, -150) -- the fountain, in the middle of the square
	local function look(step: string, at: Vector3, carry: string?, wants: boolean)
		player:SetAttribute(CarryRules.ATTRIBUTE, carry)
		moveTo(at, 1.2)
		UI.closeAll() -- a ring the walk ended on
		UIShim.advance(1.2)
		local bar = player.PlayerGui:FindFirstChild("HomeBar")
		local pill = if bar then bar:FindFirstChild("HomeSpa") else nil
		local shows = pill ~= nil and pill.Visible
		out(`CHECK SpaButton:{step}`)
		if shows ~= wants then
			out(
				`FAIL SpaButton:{step} the Spa button {if shows then "shows" else "is hidden"} (wants it {if wants
					then "shown"
					else "hidden"})`
			)
		end
	end
	if LiveFlags.isOn(TownMapRules.FLAG) and LiveFlags.isOn(TownMapRules.FAR_FLAG) then
		-- (homeGone, issue 4763) dev has the button taken away: these steps are the button as it was
		local GONE = LiveFlags.ATTRIBUTE_PREFIX .. TownMapRules.GONE_FLAG
		local gone = LiveFlags.isOn(TownMapRules.GONE_FLAG)
		ReplicatedStorage:SetAttribute(GONE, false)
		look("home", home, CarryRules.DOOR, false)
		look("far", far, nil, true)
		look("far-cat-waiting", far, CarryRules.DOOR, true)
		look("far-cat-in-arms", far, CarryRules.ARMS, false)
		-- (teleportSpa, issue 4005) a menu opened far from home: the button and the stands' names go within a frame or two,
		-- not at the controller's next look, stay away while it is open, and come back once it closes
		if LiveFlags.isOn(TownMapRules.TELEPORT_FLAG) then
			local StationTitleViewRules = need("ReplicatedStorage.Shared.StationTitleViewRules")
			local titles = need(CONTROLLERS .. "StationTitleController")
			titles.Init(all)
			titles.Start()
			look("far-again", far, nil, true)
			local pill = player.PlayerGui:FindFirstChild("HomeBar"):FindFirstChild("HomeSpa")
			local function namesShown(): (number, number)
				local shown, count = 0, 0
				for _, model in stations:GetChildren() do
					local name = model:FindFirstChild(StationTitleViewRules.NAME, true)
					if name then
						count += 1
						shown += if name.Enabled then 1 else 0
					end
				end
				return shown, count
			end
			local before, count = namesShown()
			out(`CHECK SpaButton:menu ({before} of {count} stand names shown before)`)
			if count == 0 or before == 0 then
				out("FAIL SpaButton:menu no stand name shows with no menu open, so hiding them proves nothing")
			end
			local function expectHidden(step: string)
				local shown = namesShown()
				if pill.Visible then
					out(`FAIL SpaButton:{step} the Spa button shows over the open menu`)
				end
				if shown > 0 then
					out(`FAIL SpaButton:{step} {shown} stand names show over the open menu`)
				end
			end
			for _, window in { "Shop", "CatPass", "Pets" } do
				UI.open(window)
				UIShim.advance(0.05)
				if not UI.isOpen(window) then
					out(`FAIL SpaButton:menu-{window} the window did not open`)
				end
				expectHidden(`menu-{window}-opens`)
				UIShim.advance(1)
				expectHidden(`menu-{window}-open`)
				UI.closeAll()
				UIShim.advance(1.2)
				if not pill.Visible then
					out(`FAIL SpaButton:menu-{window}-closed the Spa button did not come back`)
				end
				if namesShown() < before then
					out(`FAIL SpaButton:menu-{window}-closed the stand names did not come back`)
				end
			end
			local words = pill:FindFirstChild("Label")
			if words == nil or words.Text ~= TownMapRules.TELEPORT_WORD then
				out("FAIL SpaButton:word the button does not read Teleport Spa")
			end
		end
		look("back-home", home, CarryRules.DOOR, false)
		-- and with it taken away: at home, far out, and far out with the older round house in the pill's place
		look("far-before-gone", far, nil, true)
		ReplicatedStorage:SetAttribute(GONE, true)
		look("gone-far", far, nil, false)
		look("gone-home", home, CarryRules.DOOR, false)
		local FAR = LiveFlags.ATTRIBUTE_PREFIX .. TownMapRules.FAR_FLAG
		ReplicatedStorage:SetAttribute(FAR, false)
		look("gone-far-old", far, nil, false)
		local old = player.PlayerGui:FindFirstChild("HomeBar"):FindFirstChild("Home")
		if old and old.Visible then
			out("FAIL SpaButton:gone-far-old the older round Home button came back")
		end
		ReplicatedStorage:SetAttribute(FAR, true)
		ReplicatedStorage:SetAttribute(GONE, gone)
	end
end

local stood = {}
for _, model in stations:GetChildren() do
	table.insert(stood, model.Name)
end
table.sort(stood)
out(`NOTE stations {table.concat(stood, " ")}`)
return table.concat(lines, "\n")
