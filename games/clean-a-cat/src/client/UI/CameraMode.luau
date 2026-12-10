--!strict
-- CameraMode: the Settings switch "Camera mode" for recording videos (switch cameraMode, issue 2777). Derek,
-- 2026-12-10: "Make sure no bloated ui on screen maybe add a camera mode to settings that when toggled on hides all ui
-- other then settings etc good for videos."
--
-- While it is on, on this device only:
--   * every ScreenGui under the PlayerGui is off (the HUD, the top row, pills, toasts, pointers, the wash bars), except
--     the screen effects that belong in a shot (KEEP_SCREENS: the photo flash, the bubble wipe, the pet reveal, the
--     town travel fade, the loading screen), Roblox's own Freecam and the phone's thumbstick;
--   * every BillboardGui in the world is off (name and heart bars, labels, prompt pills, bubbles), except the sleepy Zzz
--     over cats and pets (KEEP_BOARDS); SurfaceGuis stay, they are the signs and boards of the world;
--   * every name tag over a Humanoid (players, customers, helpers) is off;
--   * the guides in the world are hidden (issue 2820, Derek 2026-12-10: "I also see some of the arrow tips in the
--     background of video shots"): the floor trail's arrows and ring (Spa/FloorTrail), the guide line and its
--     arrowhead (Effects/TrailLine), and every piece tagged as a hint (UI/Hints: the bow ghost, outlines, paw ring);
--   * Roblox's own UI (chat window, player list, backpack, emotes) and the chat bubbles are off;
--   * other players' avatars are hidden, so a busy server does not crowd the shot;
--   * one small dark gear stays at the top right, where Settings' gear sits: a tap opens Settings, where the switch
--     turns camera mode off. Any window that opens (Settings, or a board's window from its prompt) still shows: it is
--     moved into this module's own layer while it is open and back when it closes or camera mode ends.
-- Everything gets back what it had, or what its owner set on it meanwhile: an Enabled set to true while camera mode is
-- on is remembered and put back. Nothing is saved: every join starts with camera mode off. Client only and cosmetic:
-- nothing is sent, and nothing is destroyed.
--
--   CameraMode.FLAG                       the switch key
--   CameraMode.start(playerGui, windows, openSettings)   once from UI.init: the window layers by name, and what the gear
--                                         does (opens Settings)
--   CameraMode.set(on) / CameraMode.isOn()
--   CameraMode.onChanged(fn)              fn(on) after each change (the Settings row redraws)
--
-- Time of day and Zoom (issue 2793, switch cameraLook; the store page video found the sky changes between sessions and
-- between the spa's day and the town's night, so cuts did not match): while camera mode is on and the switch is on,
-- the picked time locks the sky (Effects/Sky.setLock: day, dusk or night; "auto" is the game's own sky) and the zoom
-- sets the camera's field of view (CameraLookRules.fov, close to wide). Camera mode off lifts the lock and puts the
-- view back as it was. The picks stay for this visit, so the next take starts the same; nothing is saved.
--   CameraMode.LOOK_FLAG                  the switch key
--   CameraMode.lookShown()                whether the Time of day and Zoom rows show (camera mode on, switch on)
--   CameraMode.setTime(time) / CameraMode.time()        "auto", "day", "dusk" or "night"
--   CameraMode.setZoom(level) / CameraMode.zoom()       the slider's level 0..1
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local Workspace = game:GetService("Workspace")

local CameraLookRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CameraLookRules"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local Sky = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("Sky"))

local Hints = require(script.Parent:WaitForChild("Hints"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local CameraMode = {}

CameraMode.FLAG = "cameraMode"
CameraMode.LOOK_FLAG = CameraLookRules.FLAG

local HOLDER_NAME = "CleanACat_CameraMode" -- the open windows' layer while camera mode is on
local GEAR_NAME = "CleanACat_CameraGear"
local KEEP_SCREENS: { [string]: boolean } = {
	[HOLDER_NAME] = true,
	[GEAR_NAME] = true,
	CleanACat_Fx_PhotoFlash = true, -- Effects/PhotoFx: the photo's flash
	CleanACat_Fx_BubbleWipe = true, -- Effects/BubbleWipe: into and out of the wash screen
	CleanACat_Fx_Reveal = true, -- Effects/RevealFx: the pet reveal's blur and confetti
	TownTravelFade = true, -- TownMapController: the fade of a town trip
	LoadingScreenBack = true,
	LoadingScreenFront = true,
	PreloadWarm = true, -- UI/Preload: never on screen
	Freecam = true, -- Roblox's own free camera, for the owner's smooth shots
	TouchGui = true, -- Roblox's thumbstick and jump button: a phone could not move without them
}
local KEEP_BOARDS: { [string]: boolean } = {
	CleanACat_Fx_Zzz = true, -- Effects/CatMotion: a sleepy cat
	CleanACat_PetZzz = true, -- Effects/LaunchFx: a sleepy pet
}
-- (issue 2820) the folders the world's guides are drawn in: every part and decal in them is hidden
local GUIDE_FOLDERS: { [string]: boolean } = {
	PH_TutorialTrail = true, -- Spa/FloorTrail: the green floor arrows and the ring at the spot
	PH_TutorialLine = true, -- Spa/FloorTrail: the guide line's holder
	CleanACat_TrailLine = true, -- Effects/TrailLine: the guide line and its arrowhead
}
local CORE_TYPES = {
	Enum.CoreGuiType.Chat,
	Enum.CoreGuiType.PlayerList,
	Enum.CoreGuiType.Backpack,
	Enum.CoreGuiType.EmotesMenu,
	Enum.CoreGuiType.Health,
}
local GEAR = 44 -- px: the gear's side, the tap size
local GEAR_GAP = 12 -- px from the right edge of Roblox's top bar row

local on = false
local started = false
local playerGui: Instance? = nil
local windowLayers: { [string]: Frame } = {}
local open: (() -> ())? = nil
local listeners: { (boolean) -> () } = {}

local holder: ScreenGui? = nil
local gearGui: ScreenGui? = nil
local gear: ImageButton? = nil

local wanted: { [Instance]: boolean } = {} -- each gui switched off here, with the Enabled it should get back
local tags: { [Humanoid]: Enum.HumanoidDisplayDistanceType } = {} -- each name tag switched off, with its setting
local hidden: { [Instance]: number } = {} -- each other player's part or decal hidden, with its modifier
local moved: { [Frame]: Instance } = {} -- each window moved into the holder, with its own parent
local core: { [Enum.CoreGuiType]: boolean } = {}
local bubbles: boolean? = nil
local watch: { RBXScriptConnection } = {}

-- (cameraLook) the picks, kept for the visit, and the view to put back
local pickedTime = "auto"
local zoomLevel = CameraLookRules.level(CameraLookRules.FOV_DEFAULT)
local fovCamera: Camera? = nil -- the camera whose field of view this module set
local fovBefore: number? = nil -- that camera's own field of view before

local function lookActive(): boolean
	return on and LiveFlags.isOn(CameraMode.LOOK_FLAG)
end

-- Puts the picked time and zoom on while camera mode and the switch are on; else lifts the lock and puts the view back.
local function applyLook()
	local active = lookActive()
	Sky.setLock(if active then CameraLookRules.lock(pickedTime) else nil)
	local camera = Workspace.CurrentCamera
	local was, before = fovCamera, fovBefore
	if active and camera ~= nil then
		if was ~= camera then
			if was ~= nil and before ~= nil and was.Parent ~= nil then
				was.FieldOfView = before
			end
			fovCamera, fovBefore = camera, camera.FieldOfView
		end
		camera.FieldOfView = CameraLookRules.fov(zoomLevel)
	else
		if was ~= nil and before ~= nil and was.Parent ~= nil then
			was.FieldOfView = before
		end
		fovCamera, fovBefore = nil, nil
	end
end

local function quietGui(item: Instance)
	if wanted[item] ~= nil then
		return
	end
	local it: any = item
	wanted[item] = it.Enabled == true
	it.Enabled = false
	-- its owner may switch it on meanwhile: off again, and it gets that back at the end
	local conn: RBXScriptConnection = it:GetPropertyChangedSignal("Enabled"):Connect(function()
		if on and it.Enabled == true then
			wanted[item] = true
			it.Enabled = false
		end
	end)
	table.insert(watch, conn)
end

local function quietTag(humanoid: Humanoid)
	if tags[humanoid] ~= nil then
		return
	end
	tags[humanoid] = humanoid.DisplayDistanceType
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
end

local function hidePiece(piece: Instance)
	if hidden[piece] ~= nil then
		return
	end
	if piece:IsA("BasePart") then
		local part = piece :: BasePart
		hidden[piece] = part.LocalTransparencyModifier
		part.LocalTransparencyModifier = 1
	elseif piece:IsA("Decal") then
		local decal = piece :: any
		hidden[piece] = decal.LocalTransparencyModifier
		decal.LocalTransparencyModifier = 1
	end
end

-- Whether a ScreenGui under the PlayerGui goes off.
local function screenGoes(item: Instance): boolean
	return item:IsA("ScreenGui") and not KEEP_SCREENS[item.Name]
end

-- Anything in the world, or in the PlayerGui, that goes off: a board over a thing, or a name tag.
local function inGuide(item: Instance): boolean
	local parent = item.Parent
	while parent ~= nil and parent ~= (Workspace :: Instance) do
		if GUIDE_FOLDERS[parent.Name] then
			return true
		end
		parent = parent.Parent
	end
	return false
end

-- (issue 2820) a piece tagged as a hint: a highlight or gui goes off, a part, decal or model is hidden
local function quietHint(item: Instance)
	if item:IsA("Highlight") or item:IsA("LayerCollector") then
		quietGui(item)
		return
	end
	hidePiece(item)
	for _, piece in item:GetDescendants() do
		hidePiece(piece)
	end
end

local function worldOne(item: Instance)
	if (item:IsA("BasePart") or item:IsA("Decal")) and inGuide(item) then
		hidePiece(item)
		return
	end
	if item:IsA("BillboardGui") then
		if not KEEP_BOARDS[item.Name] then
			quietGui(item)
		end
	elseif item:IsA("Humanoid") then
		quietTag(item :: Humanoid)
	end
end

local function hideCharacter(character: Model?)
	if character == nil then
		return
	end
	for _, piece in character:GetDescendants() do
		hidePiece(piece)
	end
	table.insert(
		watch,
		character.DescendantAdded:Connect(function(piece: Instance)
			if on then
				hidePiece(piece)
			end
		end)
	)
end

local function hideOther(player: Player)
	if player == Players.LocalPlayer then
		return
	end
	hideCharacter(player.Character)
	table.insert(
		watch,
		player.CharacterAdded:Connect(function(character: Model)
			if on then
				hideCharacter(character)
			end
		end)
	)
end

-- A window that shows goes into the holder, so it is seen while its own layer is off; back when it hides.
local function placeWindow(layer: Frame)
	local box = holder
	if box == nil then
		return
	end
	local home: Instance? = moved[layer]
	local parent: Instance? = layer.Parent
	if on and layer.Visible and home == nil and parent ~= nil then
		moved[layer] = parent
		layer.Parent = box:FindFirstChild("Root")
	elseif (not on or not layer.Visible) and home ~= nil then
		moved[layer] = nil
		layer.Parent = home
	end
end

local function placeGear()
	local button = gear
	if button == nil then
		return
	end
	local camera = Workspace.CurrentCamera
	local right = (if camera then camera.ViewportSize.X else 1280) - GEAR_GAP
	local middle = 29 -- half of Roblox's 58 px top bar
	local ok, inset = pcall(function()
		return GuiService.TopbarInset
	end)
	if ok and typeof(inset) == "Rect" and inset.Height > 0 then
		right = inset.Max.X - GEAR_GAP
		middle = inset.Min.Y + inset.Height / 2
	end
	button.Position = UDim2.fromOffset(right, middle)
end

local function build(gui: Instance)
	local box = Instance.new("ScreenGui")
	box.Name = HOLDER_NAME
	box.ResetOnSpawn = false
	box.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	box.Enabled = false
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = box
	box.Parent = gui
	holder = box

	local top = Instance.new("ScreenGui")
	top.Name = GEAR_NAME
	top.ResetOnSpawn = false
	top.IgnoreGuiInset = true -- placed in Roblox's top bar row, as the HUD's own gear is
	top.DisplayOrder = 5
	top.Enabled = false
	local button = Instance.new("ImageButton")
	button.Name = "Gear"
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Size = UDim2.fromOffset(GEAR, GEAR)
	button.BackgroundColor3 = Color3.new(0, 0, 0)
	button.BackgroundTransparency = 0.5 -- Roblox's own top bar circles
	button.AutoButtonColor = true
	button.Image = ""
	button:SetAttribute("Says", "Settings: camera mode is on")
	Kit.corner(button, UDim.new(0.5, 0))
	local picture = Instance.new("Frame")
	picture.Name = "Picture"
	picture.BackgroundTransparency = 1
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.Position = UDim2.fromScale(0.5, 0.5)
	picture.Size = UDim2.fromScale(0.7, 0.7)
	picture.Parent = button
	Icons.draw("Gear", picture)
	button.Activated:Connect(function()
		local fn = open
		if fn then
			fn()
		end
	end)
	button.Parent = top
	top.Parent = gui
	gearGui, gear = top, button
	placeGear()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(placeGear)
	end
end

local function turnOn(gui: Instance)
	for _, child in gui:GetChildren() do
		if screenGoes(child) then
			quietGui(child)
		end
	end
	for _, item in Workspace:GetDescendants() do
		worldOne(item)
	end
	for _, item in gui:GetDescendants() do
		if item:IsA("BillboardGui") then
			worldOne(item)
		end
	end
	-- (issue 2820) the hint pieces, wherever they are, now and as they are tagged
	for _, item in CollectionService:GetTagged(Hints.TAG) do
		quietHint(item)
	end
	table.insert(
		watch,
		CollectionService:GetInstanceAddedSignal(Hints.TAG):Connect(function(item: Instance)
			if on then
				quietHint(item)
			end
		end)
	)
	table.insert(
		watch,
		gui.ChildAdded:Connect(function(child: Instance)
			if on and screenGoes(child) then
				quietGui(child)
			end
		end)
	)
	table.insert(
		watch,
		gui.DescendantAdded:Connect(function(item: Instance)
			if on and item:IsA("BillboardGui") then
				worldOne(item)
			end
		end)
	)
	table.insert(
		watch,
		Workspace.DescendantAdded:Connect(function(item: Instance)
			if on then
				worldOne(item)
			end
		end)
	)
	for _, player in Players:GetPlayers() do
		hideOther(player)
	end
	table.insert(
		watch,
		Players.PlayerAdded:Connect(function(player: Player)
			if on then
				hideOther(player)
			end
		end)
	)
	for _, kind in CORE_TYPES do
		core[kind] = StarterGui:GetCoreGuiEnabled(kind)
		pcall(function()
			StarterGui:SetCoreGuiEnabled(kind, false)
		end)
	end
	local config: any = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
	if config then
		bubbles = config.Enabled
		config.Enabled = false
	end
	for _, layer in windowLayers do
		placeWindow(layer)
	end
end

local function turnOff()
	for _, conn in watch do
		conn:Disconnect()
	end
	table.clear(watch)
	for layer in moved do
		placeWindow(layer)
	end
	for item, was in wanted do
		if item.Parent ~= nil then
			(item :: any).Enabled = was
		end
	end
	table.clear(wanted)
	for humanoid, kind in tags do
		if humanoid.Parent ~= nil then
			humanoid.DisplayDistanceType = kind
		end
	end
	table.clear(tags)
	for piece, modifier in hidden do
		if piece.Parent ~= nil then
			(piece :: any).LocalTransparencyModifier = modifier
		end
	end
	table.clear(hidden)
	for kind, was in core do
		pcall(function()
			StarterGui:SetCoreGuiEnabled(kind, was)
		end)
	end
	table.clear(core)
	local config: any = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
	if config and bubbles ~= nil then
		config.Enabled = bubbles
	end
	bubbles = nil
end

local function apply(want: boolean)
	local gui = playerGui
	local now = want and gui ~= nil and LiveFlags.isOn(CameraMode.FLAG)
	if now == on or gui == nil then
		return
	end
	on = now
	if on then
		turnOn(gui)
	else
		turnOff()
	end
	local box, top = holder, gearGui
	if box then
		box.Enabled = on
	end
	if top then
		top.Enabled = on
	end
	applyLook()
	for _, fn in listeners do
		task.spawn(fn, on)
	end
end

function CameraMode.start(gui: Instance, windows: { [string]: Frame }, openSettings: () -> ())
	if started then
		return
	end
	started = true
	playerGui = gui
	windowLayers = windows
	open = openSettings
	build(gui)
	for _, layer in windows do
		layer:GetPropertyChangedSignal("Visible"):Connect(function()
			placeWindow(layer)
		end)
	end
	-- the switch going off ends camera mode at once
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CameraMode.FLAG)
		:Connect(function()
			if not LiveFlags.isOn(CameraMode.FLAG) then
				apply(false)
			end
		end)
	-- (cameraLook) the switch going off lifts the lock and puts the view back at once; a new camera gets the zoom
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CameraMode.LOOK_FLAG)
		:Connect(function()
			applyLook()
			for _, fn in listeners do
				task.spawn(fn, on)
			end
		end)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(applyLook)
end

function CameraMode.set(want: boolean)
	apply(want)
end

function CameraMode.isOn(): boolean
	return on
end

function CameraMode.lookShown(): boolean
	return lookActive()
end

function CameraMode.setTime(time: string)
	pickedTime = CameraLookRules.time(time)
	applyLook()
end

function CameraMode.time(): string
	return pickedTime
end

function CameraMode.setZoom(level: number)
	zoomLevel = CameraLookRules.level(CameraLookRules.fov(level))
	applyLook()
end

function CameraMode.zoom(): number
	return zoomLevel
end

function CameraMode.onChanged(fn: (boolean) -> ())
	table.insert(listeners, fn)
end

return CameraMode
