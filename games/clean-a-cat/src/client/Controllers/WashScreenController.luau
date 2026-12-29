--!strict
-- WashScreenController: the wash minigame on its own screen (switch washScreen, issue 856). Derek on dev, 2026-11-26:
-- "make the cat washing minigame a whole different screen that it changes to can do a quick bubbly across screen
-- animation when transitioning to it after placing cat in bath, don't make it still show stuff in background that way
-- they can focus and don't have any of the regular hud on the screen during washing minigame".
--
-- While the close-up wash view is up (Spa/WashView, for a customer's cat or Suds in the opening), this:
--   * has the view come up and go down under Motion-FX's bubbly wipe (Effects/BubbleWipe, when it is there; through
--     WashView.setTransition, so the camera cuts under the cover) and draws a clean room around the shot there:
--     Model-Agent's CleanACat_Area_WashRoom, or a plain pastel box until it exists;
--   * hides on this device every other part inside the room, keeping what sits near the cat (WashScreenRules.keeps:
--     the tub or station, the cat, its bubbles), and looks again every WashScreenRules.REFRESH seconds. The spa's
--     figures (customers, the cats at the counter, helpers' kittens, pets) have CanQuery off, so the part query never
--     finds them: they are kept in a list from Workspace.SpaPlots and checked by place (Sync-Agent on PR 979: the
--     counter cats still showed against the back wall);
--   * switches off everything that draws over or through the room's walls (Spa/WashQuiet: the heart bars, name
--     tags, worker bars and other world guis, highlights, and effects of other stands inside the room), keeping the
--     wash's own pieces; Derek in Studio, 2026-11-26 10 PM ET: "during cleaning you can see the heart bars of cats in
--     the background make it a seperate screen with nothing really shown in the background";
--   * hides Roblox's player list and asks the UI to hide the regular HUD (UI.setWashFocus, Design-Agent's) while the
--     minigame's own step counter, progress bar and tool tray stay.
-- PromptController hides every prompt pill and ScrubController the Walk button under the same switch. On the way
-- out the wipe plays again and everything comes back under its cover. A later step's station moves the room with
-- the shot. Client only, nothing is sent: the wash's server checks do not change.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local WashScreenRules = require(Shared:WaitForChild("WashScreenRules"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local BubbleWipe = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("BubbleWipe"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))
local WashGlide = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("WashGlide"))
local WashQuiet = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("WashQuiet"))
local WashView = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("WashView"))

local WashScreenController = {}

local player = Players.LocalPlayer
local up = false -- the wash screen is up (or its wipe in is under way)
local turn = 0 -- bumped on every change, so a stale wipe or look does nothing
local room: Model? = nil
local roomAt: Vector3? = nil -- the spot the room stands on
local roomAhead: Vector3? = nil -- (washTubsHide) the way the room faces; nil looks for clutter along the world's axes
local hidden: { [Instance]: number } = {} -- each part, decal or texture hidden here, with its own fade to put back
local playerListWas: boolean? = nil
local unqueried: { [BasePart]: boolean } = {} -- the plots' parts with CanQuery off, which a part query skips
local plotsWatch: RBXScriptConnection? = nil
local marked: { [BasePart]: boolean } = {} -- (washClear) every part of a marked prop: never kept as the station's
local markedWatch: RBXScriptConnection? = nil -- (washClear) for a marked prop put under Workspace while the screen is up
local WASH_FOLDER = "PH_SpaPrototype" -- ScrubController's folder: the cat in the tub, the bow buttons
local FX_PREFIX = "CleanACat_Fx" -- the effects' folders in Workspace

local function on(): boolean
	return WashScreenRules.on(LiveFlags.isOn)
end

-- (switch washSolo, issue 1268) Derek on dev, 2026-11-30: "in the background during minigame can see customer desk
-- cats flashing in and out of frame, and helper holding/walking with cats in and out and can hear other stuff from
-- shop it should be completely different screen/noises". The look every REFRESH seconds left a figure showing until it
-- came, and the effects' figure copies (a crate's cat walking out, a leaving customer's cat, a helper's tool) sat in
-- CleanACat_Fx folders the wash counts as its own. With washSolo on, while the screen is up:
--   * every figure is hidden at once and kept hidden every frame, wherever it stands, unless it is at the tub
--     (WashScreenRules.keeps): the plots' figures (parts with CanQuery off, or in a Model with a Humanoid or an
--     AnimationController), the effects' figure folders in SOLO_FOLDERS, the pets, and the cats carried in Workspace;
--   * every 3D sound in Workspace away from the tub plays through HUSH_GROUP, a SoundGroup at volume 0, and gets its
--     own group back when the screen closes. 2D sounds (the music, the UI, the wash's own cues) are untouched.
local SOLO_FLAG = "washSolo"
local SOLO_FOLDERS = table.freeze({
	CleanACat_Fx_CounterCrate = true,
	CleanACat_Fx_CatWalkOut = true,
	CleanACat_OwnerWaits = true, -- (switch ownerPickup) owners waiting by the door
	CleanACat_Fx_CatGoingHome = true,
	CleanACat_Fx_Leaving = true,
	CleanACat_Fx_HelperTool = true,
	CleanACat_Fx_HelperWater = true,
	CleanACat_Fx_HelperWaterEnd = true,
	CleanACat_Fx_HelperPuff = true,
	CleanACat_Fx_HelperTip = true,
	CleanACat_Fx_WorkerBar = true,
	CleanACat_Fx_Zzz = true,
	CleanACat_Pets = true,
	CleanACat_OtherCarriedCat = true,
}) :: { [string]: boolean }
local CAT_PREFIX = "CleanACat_Cat_" -- a helper's carried cat, cloned straight into Workspace
local HUSH_GROUP = "CleanACat_WashHush"
-- each figure part: true when it is hidden wherever it stands (washStage), false when it stays shown at the tub
local soloParts: { [BasePart]: boolean } = {}
local soloWatch: { RBXScriptConnection } = {}
type Hushed = { group: SoundGroup?, watch: { RBXScriptConnection } }
local hushed: { [Sound]: Hushed } = {}
local sounds: { [Sound]: RBXScriptConnection } = {}

-- (switch washGlide, issue 3147) The room's preparation: the passes over Workspace that enter() made in the one frame
-- the screen swapped (the plots' figures, every figure and sound for washSolo, every world gui and effect for
-- WashQuiet), the main part of the 145 to 155 ms hitch Sync timed on every way in. With washGlide they run while the
-- camera glides in, SLICE seconds a frame, and the veil waits for them; enter() then only places the room.
local prep = {
	turn = 0, -- bumped to stop a running pass
	active = false, -- prepared (or preparing) for the next enter()
	done = false, -- the pass has finished
	quiet = {} :: { Instance }, -- WashQuiet's candidates, found by the pass and added since
	watch = nil :: RBXScriptConnection?,
}

-- (switch washStage, issue 2619) the wash room as a stage of its own: see WashScreenRules.STAGE_FLAG. It needs the
-- figure hiding of washSolo, so it runs that too.
local function stageOn(): boolean
	return on() and LiveFlags.isOn(WashScreenRules.STAGE_FLAG)
end

-- (switch washLight, issue 5253) soloHide and reseal looked at every hidden part of the town on every frame of a wash:
-- 28 ms in 0.45 s on a fast PC, and a slow phone pays several times that. With washStage each hidden part has a guard
-- that undoes another write to its fade at once, and with washSeal hideClutter sets every fade again each
-- SEAL_REFRESH seconds. So with this switch a frame only looks at the figures not hidden yet, and the loose parts are
-- looked at every SEAL_REFRESH seconds. Needs both of those switches.
local function lightOn(): boolean
	return stageOn()
		and LiveFlags.isOn(WashScreenRules.SEAL_FLAG)
		and LiveFlags.isOn(WashScreenRules.LIGHT_FLAG)
end

local function soloOn(): boolean
	return on() and (LiveFlags.isOn(SOLO_FLAG) or LiveFlags.isOn(WashScreenRules.STAGE_FLAG))
end

-- Is a Workspace or Terrain child named `name` one of the wash's own effects (with washStage, never a helper's)?
local function isWashFx(name: string): boolean
	return WashScreenRules.washFx(name, stageOn())
end

-- (washToolSeen, issue 2814) Is Workspace child `top` a model of the wash's own that sits loose in Workspace (Spa/
-- ToolOnCat's tool on the cat)? Never hidden, whatever its distance from the tub.
local function ownTool(top: Instance): boolean
	return WashScreenRules.ownMark(
		top:GetAttribute(WashScreenRules.OWN_ATTRIBUTE),
		on() and LiveFlags.isOn(WashScreenRules.TOOL_FLAG)
	)
end

-- (washTubsHide, issue 4687) Is `model` a helper's wash stand (the cat and the helper at it are inside it), or a tub
-- built for one? The player's own tub is neither.
local function helperStand(model: Instance): boolean
	return model:GetAttribute(WorkerRules.WORKER_ATTRIBUTE) ~= nil
		or SpaLayout.TIDY_HIDES[model.Name] == true
end

-- (washTubsHide) `point` as WashScreenRules.inRoom and reaches take it for the room that is up.
local function toRoom(point: Vector3): Vector3
	local at, ahead = roomAt, roomAhead
	return if at and ahead then WashScreenRules.turned(point, at, ahead) else point
end

-- (washStage) Is `item` a figure's, or a helper's effect, wherever it stands? `top` is the Workspace or Terrain child
-- it sits under. The player's own avatar and carried cat (WashView and CarryController look after those), the room,
-- the wash's folder and the wash's own effects never are.
local function stageForeign(item: Instance, top: Instance): boolean
	local name = top.Name
	if
		top == room
		or top == player.Character
		or name == WASH_FOLDER
		or name == "CleanACat_CarriedCat"
		or WashScreenRules.washFx(name, true)
		or ownTool(top)
	then
		return false
	end
	if
		string.sub(name, 1, #FX_PREFIX) == FX_PREFIX
		or (top:IsA("Model") and Players:GetPlayerFromCharacter(top :: Model) ~= nil)
	then
		return true -- a helper's effects (or another figure's), or another player
	end
	local tubs = LiveFlags.isOn(WashScreenRules.TUBS_FLAG)
	local at: Instance? = item
	while at do
		if
			at:IsA("Model")
			and (
				WashScreenRules.figureName(at.Name)
				or (tubs and helperStand(at))
				or at:FindFirstChildWhichIsA("Humanoid") ~= nil
				or at:FindFirstChildWhichIsA("AnimationController") ~= nil
			)
		then
			return true
		end
		if at == top then
			break
		end
		at = at.Parent
	end
	return WashScreenRules.figureName(name)
end

-- Motion-FX's wipe (Effects/BubbleWipe): covers the screen, calls onCovered once while covered, then uncovers. If it
-- fails, onCovered runs at once, and if it never calls back it runs after COVER_TIMEOUT anyway (Review-QA on #860),
-- so the screen never waits on it.
local COVER_TIMEOUT = 1
local function wipe(onCovered: () -> ())
	local called = false
	local function once()
		if not called then
			called = true
			onCovered()
		end
	end
	-- the wipe first waits for a photo card to print (BubbleWipe.holdFor, PR 938), so the fallback waits as long
	task.delay(COVER_TIMEOUT + BubbleWipe.holdFor(), once)
	local ok = pcall(BubbleWipe.play, once)
	if not ok then
		once()
	end
end

local function setFocus(focused: boolean)
	-- Design-Agent's UI.setWashFocus hides the regular HUD; until it is merged there is nothing to call
	local set: any = (UI :: any).setWashFocus
	if type(set) == "function" then
		(set :: any)(focused)
	end
	pcall(function()
		if focused then
			if playerListWas == nil then
				playerListWas = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList)
			end
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		elseif playerListWas ~= nil then
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, playerListWas)
			playerListWas = nil
		end
	end)
end

-- (washStage) each hidden item's watch on its fade: other code that writes it (a carry's fade in, a figure's show) is
-- undone at once, before the frame draws, instead of on the next look.
local guards: { [Instance]: RBXScriptConnection } = {}

local function guard(item: Instance)
	if guards[item] or not stageOn() then
		return
	end
	local it: any = item -- a part, decal or texture: each has the fade
	local changed: RBXScriptSignal = it:GetPropertyChangedSignal("LocalTransparencyModifier")
	guards[item] = changed:Connect(function()
		if up and hidden[item] ~= nil and it.LocalTransparencyModifier ~= 1 then
			it.LocalTransparencyModifier = 1
		end
	end)
end

local function hideOne(item: Instance)
	if hidden[item] == nil then
		hidden[item] = (item :: any).LocalTransparencyModifier
	end
	(item :: any).LocalTransparencyModifier = 1
	guard(item)
end

local function unguardAll()
	for _, connection in guards do
		connection:Disconnect()
	end
	table.clear(guards)
end

local function showAll()
	unguardAll()
	for item, was in hidden do
		if item.Parent then
			(item :: any).LocalTransparencyModifier = was
		end
	end
	table.clear(hidden)
end

local function track(item: Instance)
	if item:IsA("BasePart") and not (item :: BasePart).CanQuery then
		unqueried[item :: BasePart] = true
	end
end

-- (washSeal) A part added to a plot while the screen is up, hidden at once when any of it may reach into the room
-- and it is not the station's (the next look would only catch it a moment later).
local function hideIfInRoom(item: Instance)
	local at = roomAt
	if at == nil or not item:IsA("BasePart") or not LiveFlags.isOn(WashScreenRules.SEAL_FLAG) then
		return
	end
	local part = item :: BasePart
	local clear = LiveFlags.isOn(WashScreenRules.CLEAR_FLAG)
	if
		hidden[part] == nil
		and WashScreenRules.reaches(toRoom(part.Position), part.Size.Magnitude / 2, at)
		and not WashScreenRules.keepsPart(part.Position, part.Size, at, clear)
	then
		hideOne(part)
	end
end

-- (washSeal) Parts straight under Workspace with CanQuery off, outside the plots: a helper's carried cat is a copy
-- put there (HelperFetchController), which neither the room's part query nor its list of the plots' parts saw, so
-- it walked through the wash in full view. Listed at the start and as they come; checked every frame in reseal.
local seal = {
	loose = {} :: { [BasePart]: boolean },
	watch = nil :: RBXScriptConnection?,
	lookedAt = 0, -- (washLight) os.clock of the last look at the loose parts
}

local function looseChild(child: Instance)
	if
		child.Name == SpaLayout.PLOTS_FOLDER
		or child.Name == WASH_FOLDER
		or isWashFx(child.Name)
		or child == room
		or child == player.Character
		or child.Name == "CleanACat_CarriedCat" -- the player's own cat hopping into the tub (CarryController)
		or ownTool(child)
		or child:IsA("Terrain")
		or child:IsA("Camera")
	then
		return
	end
	if child:IsA("BasePart") and not (child :: BasePart).CanQuery then
		seal.loose[child :: BasePart] = true
	end
	for _, item in child:GetDescendants() do
		if item:IsA("BasePart") and not (item :: BasePart).CanQuery then
			seal.loose[item :: BasePart] = true
		end
	end
end

local function trackLoose()
	for _, child in Workspace:GetChildren() do
		looseChild(child)
	end
	seal.watch = Workspace.ChildAdded:Connect(function(child: Instance)
		task.defer(function()
			if up and child.Parent == Workspace then
				looseChild(child)
			end
		end)
	end)
end

local function untrackLoose()
	local watch = seal.watch
	seal.watch = nil
	if watch then
		watch:Disconnect()
	end
	table.clear(seal.loose)
end

-- (washSeal) Every part the room hid, hidden again just before the frame draws: a carry's fade or a figure's show
-- may have written its own modifier since. And a loose part (a helper's carried cat) that reaches into the room is
-- hidden on the frame it does.
local SEAL_STEP = "CleanACat_WashSeal"
local function reseal()
	if lightOn() then
		local now = os.clock()
		if now - seal.lookedAt < WashScreenRules.SEAL_REFRESH then
			return
		end
		seal.lookedAt = now
	else
		for item in hidden do
			if item.Parent and (item :: any).LocalTransparencyModifier ~= 1 then
				(item :: any).LocalTransparencyModifier = 1
			end
		end
	end
	local at = roomAt
	if at == nil then
		return
	end
	local clear = LiveFlags.isOn(WashScreenRules.CLEAR_FLAG)
	for part in seal.loose do
		if not part:IsDescendantOf(Workspace) then
			seal.loose[part] = nil
		elseif
			hidden[part] == nil
			and WashScreenRules.reaches(toRoom(part.Position), part.Size.Magnitude / 2, at)
			and not WashScreenRules.keepsPart(part.Position, part.Size, at, clear)
		then
			hideOne(part)
			for _, child in part:GetChildren() do
				if child:IsA("Decal") or child:IsA("Texture") then
					hideOne(child)
				end
			end
		end
	end
end

-- Lists the plots' parts with CanQuery off now.
local function scanPlots()
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	if not plots then
		return
	end
	for _, item in plots:GetDescendants() do
		track(item)
	end
end

-- Lists each part added to the plots while the wash screen is up (or being prepared, washGlide).
local function watchPlots()
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	if not plots then
		return
	end
	local old = plotsWatch
	if old then
		old:Disconnect()
	end
	plotsWatch = plots.DescendantAdded:Connect(function(item: Instance)
		-- a figure's parts are set up after they are parented: look once that is done
		task.defer(function()
			if (up or prep.active) and item.Parent then
				track(item)
				hideIfInRoom(item)
			end
		end)
	end)
end

-- Lists the plots' parts with CanQuery off now, and each one added while the wash screen is up.
local function trackPlots()
	scanPlots()
	watchPlots()
end

-- (washClear) Lists the parts of every marked prop straight under Workspace (Spa/BoardProp's boards: CanQuery off
-- and not in a plot, so nothing else here sees them), now and for one put there while the wash screen is up.
local function trackMarked()
	if not LiveFlags.isOn(WashScreenRules.CLEAR_FLAG) then
		return
	end
	local function look(child: Instance)
		if child:GetAttribute(WashScreenRules.HIDE_ATTRIBUTE) ~= true then
			return
		end
		if child:IsA("BasePart") then
			marked[child :: BasePart] = true
		end
		for _, item in child:GetDescendants() do
			if item:IsA("BasePart") then
				marked[item :: BasePart] = true
			end
		end
	end
	for _, child in Workspace:GetChildren() do
		look(child)
	end
	markedWatch = Workspace.ChildAdded:Connect(function(child: Instance)
		task.defer(function()
			if up and child.Parent == Workspace then
				look(child)
			end
		end)
	end)
end

local function untrackPlots()
	local watch = plotsWatch
	plotsWatch = nil
	if watch then
		watch:Disconnect()
	end
	local markWatch = markedWatch
	markedWatch = nil
	if markWatch then
		markWatch:Disconnect()
	end
	table.clear(unqueried)
	table.clear(marked)
end

-- Hides every part in the room around `spot` but the room itself, the player's own character (WashView hides it)
-- and what sits near the cat; parts already hidden get their fade again, since a walk or effect may have reset it.
local function hideClutter(spot: Vector3)
	for item in hidden do
		if item.Parent then
			(item :: any).LocalTransparencyModifier = 1
		else
			hidden[item] = nil
			local watch = guards[item]
			guards[item] = nil
			if watch then
				watch:Disconnect()
			end
		end
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip: { Instance } = {}
	if room then
		table.insert(skip, room :: Model)
	end
	if player.Character then
		table.insert(skip, player.Character :: Model)
	end
	-- the wash's own pieces: ScrubController's folder (the cat, the bow buttons) and the effects' folders (suds, foam)
	for _, child in Workspace:GetChildren() do
		if child.Name == WASH_FOLDER or isWashFx(child.Name) then
			table.insert(skip, child)
		end
	end
	params.FilterDescendantsInstances = skip
	local clear = LiveFlags.isOn(WashScreenRules.CLEAR_FLAG) -- a long part is never kept as the station's
	local h = WashScreenRules.HALF
	local middle = spot + Vector3.new(0, WashScreenRules.HEIGHT / 2, 0)
	local ahead = roomAhead
	local centre = if ahead then CFrame.lookAt(middle, middle + ahead) else CFrame.new(middle)
	local size = Vector3.new(h * 2, WashScreenRules.HEIGHT + 2, h * 2)
	for _, part in Workspace:GetPartBoundsInBox(centre, size, params) do
		if
			hidden[part] ~= nil
			or part:IsA("Terrain")
			or WashScreenRules.keepsPart(part.Position, part.Size, spot, clear)
		then
			continue
		end
		hideOne(part)
		for _, child in part:GetChildren() do
			if child:IsA("Decal") or child:IsA("Texture") then
				hideOne(child)
			end
		end
	end
	-- the figures the query cannot see: by place, counting a part as in the room when any of it may reach inside
	for part in unqueried do
		if not part:IsDescendantOf(Workspace) then
			unqueried[part] = nil
		elseif
			hidden[part] == nil
			and WashScreenRules.reaches(toRoom(part.Position), part.Size.Magnitude / 2, spot)
			and not WashScreenRules.keepsPart(part.Position, part.Size, spot, clear)
		then
			hideOne(part)
			for _, child in part:GetChildren() do
				if child:IsA("Decal") or child:IsA("Texture") then
					hideOne(child)
				end
			end
		end
	end
	-- (washClear) a marked prop is no part of the station, however near the cat a piece of it stands (Sync-Agent's
	-- dev check of 2026-12-03: one post of the Tools board stayed, kept as the station's): all of it in reach goes
	for part in marked do
		if not part:IsDescendantOf(Workspace) then
			marked[part] = nil
		elseif
			hidden[part] == nil
			and WashScreenRules.reaches(toRoom(part.Position), part.Size.Magnitude / 2, spot)
		then
			hideOne(part)
			for _, child in part:GetChildren() do
				if child:IsA("Decal") or child:IsA("Texture") then
					hideOne(child)
				end
			end
		end
	end
end

-- The placeholder room: a floor, a ceiling and four walls of WashScreenRules' size, in Bubble Pastel colours.
local function placeholder(pivot: CFrame): Model
	local model = Instance.new("Model")
	local h, height, wall = WashScreenRules.HALF, WashScreenRules.HEIGHT, WashScreenRules.WALL
	local lift = WashScreenRules.FLOOR_LIFT
	local function slab(name: string, size: Vector3, offset: Vector3, color: Color3)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.CFrame = pivot * CFrame.new(offset)
		part.Color = color
		part.Material = Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = model
	end
	local span = h * 2 + wall * 2
	slab(
		"Floor",
		Vector3.new(span, wall, span),
		Vector3.new(0, lift - wall / 2, 0),
		WashScreenRules.FLOOR_COLOR
	)
	slab(
		"Ceiling",
		Vector3.new(span, wall, span),
		Vector3.new(0, height + wall / 2, 0),
		WashScreenRules.WALL_COLOR
	)
	slab(
		"Back",
		Vector3.new(span, height, wall),
		Vector3.new(0, height / 2, -h - wall / 2),
		WashScreenRules.WALL_COLOR
	)
	slab(
		"Front",
		Vector3.new(span, height, wall),
		Vector3.new(0, height / 2, h + wall / 2),
		WashScreenRules.WALL_COLOR
	)
	slab(
		"Left",
		Vector3.new(wall, height, span),
		Vector3.new(-h - wall / 2, height / 2, 0),
		WashScreenRules.WALL_COLOR
	)
	slab(
		"Right",
		Vector3.new(wall, height, span),
		Vector3.new(h + wall / 2, height / 2, 0),
		WashScreenRules.WALL_COLOR
	)
	return model
end

-- (washStage) An effect (a particle, beam or trail) that goes off wherever it is: a helper's water line on Terrain,
-- the puffs on a helper's tool, anything on a figure.
local function stageEffect(item: Instance): boolean
	local top: Instance? = item
	while
		top
		and top.Parent ~= (Workspace :: Instance)
		and top.Parent ~= (Workspace.Terrain :: Instance)
	do
		top = top.Parent
	end
	return top ~= nil and stageForeign(item, top)
end

-- The wash's own pieces, which stay drawn: the room, ScrubController's folder (the cat, its paw marker and ring) and
-- the effects' folders (suds, foam, glows).
local function washOwns(item: Instance): boolean
	local at: Instance? = item
	while at and at ~= (Workspace :: Instance) do
		if at == room then
			return true
		end
		local parent = at.Parent
		if parent == (Workspace :: Instance) then
			return at.Name == WASH_FOLDER or isWashFx(at.Name) or ownTool(at)
		end
		-- the effects' pooled emitters sit on Terrain attachments (Effects.stream's foam, spray, shower): theirs too, so
		-- the scrub foam shows on the wash screen and is not turned back on when it closes (Sync's trace on a77e3e6)
		if parent == (Workspace.Terrain :: Instance) then
			return isWashFx(at.Name)
		end
		at = parent
	end
	return false
end

-- (washSolo) The Workspace child `item` sits under, or nil when it is not in Workspace.
local function topOf(item: Instance): Instance?
	local at: Instance? = item
	while at do
		local parent = at.Parent
		if parent == (Workspace :: Instance) then
			return at
		end
		at = parent
	end
	return nil
end

local function inFigure(part: BasePart, top: Instance): boolean
	if not part.CanQuery then
		return true
	end
	local at: Instance? = part.Parent
	while at and at ~= top do
		if
			at:IsA("Model")
			and (
				at:FindFirstChildWhichIsA("Humanoid") ~= nil
				or at:FindFirstChildWhichIsA("AnimationController") ~= nil
			)
		then
			return true
		end
		at = at.Parent
	end
	return false
end

-- (washSolo) Is `part` a figure's (see SOLO_FLAG)?
local function isFigure(part: BasePart): boolean
	local top = topOf(part)
	if top == nil or top == room or top.Name == WASH_FOLDER then
		return false
	end
	if
		SOLO_FOLDERS[top.Name]
		or (top:IsA("Model") and string.sub(top.Name, 1, #CAT_PREFIX) == CAT_PREFIX)
	then
		return true
	end
	return top.Name == SpaLayout.PLOTS_FOLDER and inFigure(part, top)
end

local function soloTrack(item: Instance)
	if not item:IsA("BasePart") then
		return
	end
	local part = item :: BasePart
	local top = if stageOn() then topOf(part) else nil
	if top and stageForeign(part, top) then
		soloParts[part] = true
	elseif isFigure(part) then
		soloParts[part] = false
	end
end

-- (washSolo) Every figure part away from the tub is hidden, again each frame, since a walk or an effect may reset it.
local function soloHide()
	local at = roomAt
	if at == nil then
		return
	end
	local light = lightOn()
	for part, anywhere in soloParts do
		if light and hidden[part] ~= nil then
			continue -- its guard keeps it hidden
		end
		if not part:IsDescendantOf(Workspace) then
			soloParts[part] = nil
		elseif anywhere or not WashScreenRules.keeps(part.Position, at) then
			if hidden[part] == nil then
				for _, child in part:GetChildren() do
					if child:IsA("Decal") or child:IsA("Texture") then
						hideOne(child)
					end
				end
			end
			if hidden[part] == nil or part.LocalTransparencyModifier ~= 1 then
				hideOne(part)
			end
		end
	end
end

local function hushGroup(): SoundGroup
	local found = SoundService:FindFirstChild(HUSH_GROUP)
	if found and found:IsA("SoundGroup") then
		return found :: SoundGroup
	end
	local made = Instance.new("SoundGroup")
	made.Name = HUSH_GROUP
	made.Volume = 0
	made.Parent = SoundService
	return made
end

local function unhush(sound: Sound)
	local entry = hushed[sound]
	if entry == nil then
		return
	end
	hushed[sound] = nil
	for _, connection in entry.watch do
		connection:Disconnect()
	end
	if sound.SoundGroup and sound.SoundGroup.Name == HUSH_GROUP then
		sound.SoundGroup = entry.group
	end
end

-- (washSolo) Where a 3D sound plays from, or nil for a 2D one.
local function soundAt(sound: Sound): Vector3?
	local parent = sound.Parent
	if parent and parent:IsA("BasePart") then
		return (parent :: BasePart).Position
	elseif parent and parent:IsA("Attachment") then
		return (parent :: Attachment).WorldPosition
	end
	return nil
end

-- (washSolo) Hushes `sound` while it plays from away from the tub, and gives it back its group when it moves there
-- (Audio's pooled voices move from part to part) or the screen closes.
local function judgeSound(sound: Sound)
	local spot = roomAt
	local from = soundAt(sound)
	local top = topOf(sound)
	local away = up
		and soloOn()
		and spot ~= nil
		and from ~= nil
		and top ~= nil
		and top ~= room
		and top.Name ~= WASH_FOLDER
		and not WashScreenRules.keeps(from, spot)
	if not away then
		unhush(sound)
		return
	end
	if hushed[sound] then
		return
	end
	local group = hushGroup()
	local entry: Hushed = { group = sound.SoundGroup, watch = {} }
	hushed[sound] = entry
	sound.SoundGroup = group
	-- Audio may set a group meanwhile: remembered for the end, and hushed again
	table.insert(
		entry.watch,
		sound:GetPropertyChangedSignal("SoundGroup"):Connect(function()
			if hushed[sound] == entry and sound.SoundGroup ~= group then
				entry.group = sound.SoundGroup
				sound.SoundGroup = group
			end
		end)
	)
end

local function watchSound(sound: Sound)
	if sounds[sound] then
		return
	end
	sounds[sound] = sound.AncestryChanged:Connect(function()
		judgeSound(sound)
	end)
	judgeSound(sound)
end

-- (washSolo) Looks at one Workspace item: a sound is watched, a figure's part listed.
local function soloLook(item: Instance)
	if item:IsA("Sound") then
		watchSound(item :: Sound)
	else
		soloTrack(item)
	end
end

local function soloScan()
	for _, item in Workspace:GetDescendants() do
		soloLook(item)
	end
end

-- (washSolo) Watches for figures and sounds added while the screen is up (or being prepared, washGlide), and hides
-- the figures every frame.
local function soloListen()
	table.insert(
		soloWatch,
		Workspace.DescendantAdded:Connect(function(item: Instance)
			if item:IsA("Sound") then
				watchSound(item :: Sound)
				return
			end
			-- a figure's parts are set up after they are parented: look once that is done
			task.defer(function()
				if (up or prep.active) and item.Parent then
					soloTrack(item)
				end
			end)
		end)
	)
	table.insert(soloWatch, RunService.RenderStepped:Connect(soloHide))
end

local function soloStart()
	if not soloOn() then
		return
	end
	soloScan()
	soloListen()
	soloHide()
end

local function soloStop()
	for _, connection in soloWatch do
		connection:Disconnect()
	end
	table.clear(soloWatch)
	table.clear(soloParts)
	for sound, connection in sounds do
		connection:Disconnect()
		unhush(sound)
	end
	table.clear(sounds)
	for sound in hushed do
		unhush(sound)
	end
end

-- (washGlide) Stops a preparation that no screen came up for: its watchers and lists go.
local function dropPrep()
	prep.turn += 1
	prep.active = false
	prep.done = false
	table.clear(prep.quiet)
	local watch = prep.watch
	prep.watch = nil
	if watch then
		watch:Disconnect()
	end
	if not up then
		untrackPlots()
		soloStop()
	end
end

-- (washGlide) Prepares the next enter() while the camera glides in: the watchers start now, so nothing added during
-- the pass is missed, and one pass over Workspace lists the plots' hidden figures, washSolo's figures and sounds, and
-- WashQuiet's guis and effects, WashGlide.SLICE seconds a frame.
local function prepare()
	dropPrep()
	prep.active = true
	local my = prep.turn
	local solo = soloOn()
	watchPlots()
	if solo then
		soloListen()
	end
	prep.watch = Workspace.DescendantAdded:Connect(function(item: Instance)
		task.defer(function()
			if prep.turn == my and prep.active and item.Parent and WashQuiet.wants(item) then
				table.insert(prep.quiet, item)
			end
		end)
	end)
	task.spawn(function()
		local began = os.clock()
		local function going(): boolean
			if os.clock() - began >= WashGlide.SLICE then
				RunService.Heartbeat:Wait()
				began = os.clock()
			end
			return prep.turn == my
		end
		for _, top in Workspace:GetChildren() do
			if prep.turn ~= my then
				return
			end
			local plot = top.Name == SpaLayout.PLOTS_FOLDER
			local items = top:GetDescendants()
			table.insert(items, top)
			for _, item in items do
				if plot then
					track(item)
				end
				if solo then
					soloLook(item)
				end
				if WashQuiet.wants(item) then
					table.insert(prep.quiet, item)
				end
				if not going() then
					return
				end
			end
		end
		if prep.turn == my then
			prep.done = true
		end
	end)
end

local function inRoom(point: Vector3): boolean
	local at = roomAt
	return at ~= nil and WashScreenRules.inRoom(toRoom(point), at)
end

local function dropRoom()
	local old = room
	room = nil
	roomAt = nil
	roomAhead = nil
	if old then
		old:Destroy()
	end
end

-- Draws the room on `spot` (flat, its front toward the camera's side) and hides what else stands in it.
local function placeRoom(spot: CFrame)
	dropRoom()
	local flat = Vector3.new(spot.LookVector.X, 0, spot.LookVector.Z)
	local ahead = if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis
	local pivot = CFrame.lookAt(spot.Position, spot.Position + ahead)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets then assets:FindFirstChild(WashScreenRules.ROOM_ASSET) else nil
	local model: Model
	if asset and asset:IsA("Model") then
		model = (asset :: Model):Clone() :: Model
		model:PivotTo(pivot)
	else
		model = placeholder(pivot)
	end
	model.Name = WashScreenRules.ROOM_NAME
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local p = part :: BasePart
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false -- the room never darkens the tub: the sun still reaches it
		end
	end
	model.Parent = Workspace
	room = model
	roomAt = spot.Position
	roomAhead = if LiveFlags.isOn(WashScreenRules.TUBS_FLAG) then ahead else nil
	hideClutter(spot.Position)
end

local function enter(my: number)
	if turn ~= my then
		return
	end
	setFocus(true)
	local spot = WashView.framing()
	-- (washGlide) prepared while the camera glided in: its watchers already run and, when its pass finished, its lists
	-- are full, so this frame only places the room. A pass the veil stopped waiting for is finished here.
	local early = prep.active
	local scanned = early and prep.done
	local found: { Instance }? = if scanned then table.clone(prep.quiet) else nil
	prep.turn += 1
	prep.active = false
	table.clear(prep.quiet)
	local prepWatch = prep.watch
	prep.watch = nil
	if prepWatch then
		prepWatch:Disconnect()
	end
	if not early then
		untrackPlots()
		trackPlots()
	elseif not scanned then
		scanPlots()
	end
	trackMarked()
	placeRoom(spot)
	WashQuiet.start(washOwns, inRoom, if stageOn() then stageEffect else nil, found)
	if not early then
		soloStart()
	elseif soloOn() then
		if not scanned then
			soloScan()
		end
		if #soloWatch == 0 then
			soloListen() -- the switch came on during the glide
		end
		for sound in sounds do
			judgeSound(sound) -- hushed now that the screen is up
		end
		soloHide()
	end
	-- (washSeal) what the room hid stays hidden every frame, whatever else wrote its modifier
	local sealed = LiveFlags.isOn(WashScreenRules.SEAL_FLAG)
	if sealed then
		untrackLoose()
		trackLoose()
		RunService:UnbindFromRenderStep(SEAL_STEP)
		RunService:BindToRenderStep(SEAL_STEP, Enum.RenderPriority.Last.Value, reseal)
	end
	-- a passer by or a new prop in the room is hidden too, while this screen is up
	task.spawn(function()
		while turn == my and up do
			task.wait(if sealed then WashScreenRules.SEAL_REFRESH else WashScreenRules.REFRESH)
			local at = roomAt
			if turn == my and up and at then
				hideClutter(at)
			end
		end
	end)
end

local function leave()
	RunService:UnbindFromRenderStep(SEAL_STEP) -- (washSeal) nothing to keep hidden now
	untrackLoose()
	soloStop()
	untrackPlots()
	WashQuiet.stop()
	dropRoom()
	showAll()
	setFocus(false)
end

-- WashView calls this as the view comes up or goes down: everything swaps under the wipe's cover, where WashView
-- also cuts the camera, so the reveal is the finished shot (Motion-FX on #860).
-- (washGlide) With `glideAt` the cover is WashGlide's veil, full `glideAt` seconds from now (after a photo card's
-- print, as the wipe): on the way in the room is prepared meanwhile and the veil waits for it.
local function cover(swap: () -> (), glideAt: number?)
	if glideAt == nil then
		wipe(swap)
		return
	end
	local entering = not up
	if entering then
		prepare()
	end
	local at = BubbleWipe.holdFor() + glideAt
	local called = false
	local function once()
		if called then
			return
		end
		called = true
		swap()
		if entering and not up and prep.active then
			dropPrep() -- the view did not come up after all
		end
	end
	-- if the veil never calls back, the screen still changes (as the wipe, Review-QA on #860)
	task.delay(at + WashGlide.MAX_WAIT + COVER_TIMEOUT, once)
	local ok = pcall(WashGlide.veil, at, function(): boolean
		return not entering or prep.done or not prep.active
	end, once)
	if not ok then
		once()
	end
end

-- Runs on every change of the view (already under the cover when the view came up or went down).
local function update()
	WashView.setTransition(if on() then cover else nil)
	local want = on() and WashView.active()
	if want and not up then
		up = true
		turn += 1
		enter(turn)
	elseif want and up then
		-- framed on a later step's station: the room follows the shot, with no wipe
		local spot = WashView.framing()
		local at = roomAt
		if at and (at - spot.Position).Magnitude > 0.5 then
			placeRoom(spot)
			WashQuiet.refresh(inRoom)
			for sound in sounds do
				judgeSound(sound) -- (washSolo) what is near the new spot plays again
			end
		end
	elseif not want and up then
		up = false
		turn += 1
		leave()
	end
end

function WashScreenController.Init(_controllers: { [string]: any }) end

function WashScreenController.Start()
	WashView.onChanged(update)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. WashScreenRules.FLAG)
		:Connect(update)
	-- (washSolo) flipped while the screen is up: it starts or stops at once; what it hid comes back when it closes
	-- (washStage) the same when the stage switch flips: its own hides start with the next wash screen
	for _, key in { SOLO_FLAG, WashScreenRules.STAGE_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. key)
			:Connect(function()
				if up then
					soloStop()
					if soloOn() then
						soloStart()
					end
				end
			end)
	end
	update()
end

return WashScreenController
