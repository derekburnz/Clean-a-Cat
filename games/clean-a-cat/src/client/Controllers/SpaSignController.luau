--!strict
-- SpaSignController: writes each spa's name on the face of its window sign (#379). Model-Agent's
-- CleanACat_Prop_WindowSign stands in every plot's Props folder (PlotService, SpaLayout.PROPS) with a blank cream
-- face, the part named Screen. This client draws a SurfaceGui on it in navy: "<owner's display name>'s" over
-- "Spa", or "Clean a Cat" over "Spa" while nobody has the plot. Each client draws every plot's sign itself, so
-- nothing new goes over the network: the owner of a plot is the player whose attribute SpaLayout.SLOT_ATTRIBUTE holds that slot. Display
-- names are Roblox's own and already moderated, so they need no text filter; a name a player types (a later spa
-- name) must go through TextService on the server before it is shown here. Behind the LiveFlags switch `spaSign`.
-- On the town ring (issue 2186, Derek 2026-12-08: "just our normal signs work fine, and that would show like the path
-- towards other people's spas") each spa also has a wooden name sign at its gate, part of Model-Agent's town model:
-- the child Model <town asset>_Gate<slot>_Screen holds its cream face, a part named Screen of the window sign's
-- size. The same card is drawn on it, with the same switches. No floating heads or bubbles.
-- On the ring the window sign is left out of the plot (SpaLayout.RING_SKIPS_PROPS, issue 2534), so only the gate sign
-- shows the name there; screenOf finds nothing and skips it.
-- (achievementTitles with achievements, issue 2184) The owner's worn title (Player attribute SpaTitle, a TitleRules
-- key set by the server) takes the bottom line's place in its own colour; titles are our own fixed names, so they
-- need no filter either.
-- (thankYouItem, issue 2359) A Thank You buyer (Player attribute ThankYouRules.ATTRIBUTE, set by the server) gets a
-- gold heart at the right end of the card, the same after one buy or many; the two lines move over to make room.
-- (patternLooks, issue 2997) The sign skin: a spa wearing a pattern look or the Bubble wallpaper (the owner's Player
-- attribute PatternLookRules.SIGN_ATTRIBUTE, set by the server) shows that pattern round a cream name plate
-- (client Spa/SignPattern); the words stay where they are.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PatternLookRules = require(Shared:WaitForChild("PatternLookRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local ThankYouRules = require(Shared:WaitForChild("ThankYouRules"))
local TitleRules = require(Shared:WaitForChild("TitleRules"))

local SignPattern = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("SignPattern"))

local FLAG = "spaSign"
local SIGN_NAME = "WindowSign" -- its entry name in SpaLayout.PROPS
local SCREEN_NAME = "Screen" -- the cream face inside the sign model
local GUI_NAME = "CleanACat_SpaSign"
local EMPTY_TEXT = "Clean a Cat" -- the top line of a free plot's sign; the bottom line is always SPA_TEXT
local SPA_TEXT = "Spa"
local INK = Color3.fromHex("2F3E5C") -- pants_navy: about 10 to 1 on the cream face
local PIXELS_PER_STUD = 60 -- the 5.5 by 1.9 stud face is a 330 by 114 canvas
local MAX_NAME = 10 -- longer display names end in "..." on the sign (shortName)
local MAX_TEXT = 56 -- short names stop growing here, so "Jo's" does not fill the whole board
local SPA_TEXT_SIZE = 34 -- "Spa" has a line of its own at one size, so it reads whatever the name above does

-- Switch signFace (issue 1257, Derek 2026-11-29: "spa sign should show roblox character face and be less in window"):
-- the owner's Roblox headshot (Players:GetUserThumbnailAsync, a small picture of their avatar's head) stands on the
-- left of the face with the two lines beside it; the sign itself is drawn a little smaller and lifted, so it covers
-- less of the front window. It is all on this client's copy of the sign: nothing changes on the server or in a save.
-- A free plot, a guest without a real user id or a thumbnail that fails keeps the plain sign.
local FACE_FLAG = "signFace"
local FACE_NAME = "Face"
local SIGN_SCALE = 0.8 -- the sign's size on this client with signFace on (1 is as built)
local SIGN_LIFT = 0.5 -- studs the sign rises with signFace on; Sync-Agent tunes both with real pixels
local FACE_WIDTH = 0.3 -- the headshot's share of the face's width
local FACE_GAP = 0.04
local HEART_NAME = "Heart"
local HEART_WIDTH = 0.14 -- the heart's share of the face's width (thankYouItem)

local SpaSignController = {}
local thumbnails: { [number]: string } = {} -- user id to the picture's content id; "" while it loads or failed
local scaled: { [Model]: { scale: number, pivot: CFrame } } = {}

local watched: { [Player]: RBXScriptConnection } = {}
local titleWatched: { [Player]: RBXScriptConnection } = {}
local heartWatched: { [Player]: RBXScriptConnection } = {}
local patternWatched: { [Player]: RBXScriptConnection } = {} -- (patternLooks)
-- still listed while they leave; a strong table (a weak one on Instances can drop a player who still exists), each
-- entry cleared once the leaver has gone
local leaving: { [Player]: boolean } = {}
local LEAVING_KEEP = 10 -- seconds a leaver stays marked: long after they are out of the player list

local function ownerOf(slot: number): Player?
	for _, player in Players:GetPlayers() do
		if not leaving[player] and SpaLayout.slotOf(player) == slot then
			return player
		end
	end
	return nil
end

-- A long display name would shrink the whole sign to a thin line nobody reads from the road (Sync-Agent's run
-- on 507cdce), so the sign keeps the first MAX_NAME - 1 characters and adds "..." (plain dots, which every font
-- has). Counted in UTF-8 characters, so a name is never cut in the middle of one.
local function shortName(name: string): string
	local length = utf8.len(name)
	if length == nil or length <= MAX_NAME then
		return name
	end
	local cut = utf8.offset(name, MAX_NAME) -- the byte where character MAX_NAME starts
	if cut == nil then
		return name
	end
	return string.sub(name, 1, cut - 1) .. "..."
end

local function signText(owner: Player?): string
	if owner == nil then
		return EMPTY_TEXT
	end
	local name = owner.DisplayName
	if name == "" then
		name = owner.Name
	end
	return `{shortName(name)}'s`
end

-- The face of slot's gate name sign on the placed town ring, or nil off the ring or before it streams in.
local function gateScreenOf(slot: number): BasePart?
	local folder = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if folder then folder:FindFirstChild(SpaLayout.RING_NAME) else nil
	local gate = if town
		then town:FindFirstChild(`{SpaLayout.RING_ASSET}_Gate{slot}_Screen`, true)
		else nil
	local screen = if gate then gate:FindFirstChild(SCREEN_NAME) else nil
	return if screen and screen:IsA("BasePart") then screen :: BasePart else nil
end

local function screenOf(plot: Model): BasePart?
	local props = plot:FindFirstChild(SpaLayout.PROPS_FOLDER)
	local sign = if props then props:FindFirstChild(SIGN_NAME) else nil
	local screen = if sign then sign:FindFirstChild(SCREEN_NAME, true) else nil
	return if screen and screen:IsA("BasePart") then screen :: BasePart else nil
end

-- Two lines: the name on top, one line scaled to fit the width (Sync-Agent's run on 02b38ae: one wrapped line
-- let "Spa" fall to a second line and shrank everything), and "Spa" below at a fixed size.
local function line(
	gui: SurfaceGui,
	name: string,
	top: number,
	height: number,
	maxSize: number
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Position = UDim2.fromScale(0.06, top)
	label.Size = UDim2.fromScale(0.88, height)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = INK
	-- TextWrapped first: in Roblox, turning TextWrapped off also turns TextScaled off (Sync-Agent's run on
	-- ff0803d drew both lines at size 8), so scaling goes on after it.
	label.TextWrapped = false
	label.TextScaled = true
	label.Parent = gui
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.Parent = label
	return label
end

local refreshFace: () -> () = function() end

-- The owner's headshot id, or nil while it loads (the load starts here, once per user) or when they have none.
local function thumbnailOf(owner: Player?): string?
	if owner == nil or owner.UserId <= 0 then
		return nil
	end
	local id = owner.UserId
	local have = thumbnails[id]
	if have == nil then
		thumbnails[id] = ""
		task.spawn(function()
			local ok, content, ready = pcall(function()
				return Players:GetUserThumbnailAsync(
					id,
					Enum.ThumbnailType.HeadShot,
					Enum.ThumbnailSize.Size100x100
				)
			end)
			if ok and ready and type(content) == "string" and content ~= "" then
				thumbnails[id] = content
				refreshFace()
			end
		end)
		return nil
	end
	return if have == "" then nil else have
end

local function placeText(gui: SurfaceGui, face: boolean)
	local name, spa = gui:FindFirstChild("Name"), gui:FindFirstChild("Spa")
	local left = if face then FACE_WIDTH + 2 * FACE_GAP else 0.06
	local right = if gui:FindFirstChild(HEART_NAME) then HEART_WIDTH + FACE_GAP else 0.06
	local width = 1 - left - right
	for _, piece in { name, spa } do
		if piece and piece:IsA("TextLabel") then
			local label = piece :: TextLabel
			label.Position = UDim2.fromScale(left, label.Position.Y.Scale)
			label.Size = UDim2.fromScale(width, label.Size.Y.Scale)
		end
	end
end

local function drawFace(gui: SurfaceGui, content: string?)
	local image = gui:FindFirstChild(FACE_NAME)
	if content == nil then
		if image then
			image:Destroy()
		end
		placeText(gui, false)
		return
	end
	if image == nil or not image:IsA("ImageLabel") then
		if image then
			image:Destroy()
		end
		local made = Instance.new("ImageLabel")
		made.Name = FACE_NAME
		made.AnchorPoint = Vector2.new(0, 0.5)
		made.Position = UDim2.fromScale(FACE_GAP, 0.5)
		made.Size = UDim2.fromScale(FACE_WIDTH, 0.86)
		made.BackgroundColor3 = Color3.fromHex("FFF6D6")
		local ratio = Instance.new("UIAspectRatioConstraint")
		ratio.Parent = made
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.2, 0)
		round.Parent = made
		local edge = Instance.new("UIStroke")
		edge.Thickness = 3
		edge.Color = INK
		edge.Parent = made
		made.Parent = gui
		image = made
	end
	(image :: ImageLabel).Image = content
	placeText(gui, true)
end

-- (thankYouItem) The gold heart at the card's right end, or none.
local function drawHeart(gui: SurfaceGui, show: boolean)
	local heart = gui:FindFirstChild(HEART_NAME)
	if not show then
		if heart then
			heart:Destroy()
		end
		return
	end
	if heart then
		return
	end
	local label = Instance.new("TextLabel")
	label.Name = HEART_NAME
	label.AnchorPoint = Vector2.new(1, 0.5)
	label.Position = UDim2.fromScale(1 - FACE_GAP / 2, 0.5)
	label.Size = UDim2.fromScale(HEART_WIDTH, 0.7)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = ThankYouRules.HEART
	label.TextColor3 = Color3.fromHex(ThankYouRules.GOLD)
	label.TextWrapped = false
	label.TextScaled = true
	local edge = Instance.new("UIStroke")
	edge.Thickness = 2
	edge.Color = INK
	edge.Parent = label
	label.Parent = gui
end

-- The sign model drawn smaller and lifted on this client while signFace is on, and put back when it goes off.
local function fitSign(plot: Model, on: boolean)
	local props = plot:FindFirstChild(SpaLayout.PROPS_FOLDER)
	local sign = if props then props:FindFirstChild(SIGN_NAME) else nil
	if sign == nil or not sign:IsA("Model") then
		return
	end
	local model = sign :: Model
	local kept = scaled[model]
	if on and kept == nil then
		scaled[model] = { scale = model:GetScale(), pivot = model:GetPivot() }
		model:ScaleTo(model:GetScale() * SIGN_SCALE)
		model:PivotTo(model:GetPivot() + Vector3.new(0, SIGN_LIFT, 0))
	elseif not on and kept ~= nil then
		model:ScaleTo(kept.scale)
		model:PivotTo(kept.pivot)
		scaled[model] = nil
	end
end

-- The owner's worn title, or nil with none or a switch off.
local function titleOf(owner: Player?): TitleRules.Title?
	if
		owner == nil
		or not LiveFlags.isOn(TitleRules.FLAG)
		or not LiveFlags.isOn("achievements")
	then
		return nil
	end
	local key = owner:GetAttribute(TitleRules.ATTRIBUTE)
	return if type(key) == "string" then TitleRules.get(key) else nil
end

local function draw(screen: BasePart, text: string, owner: Player?)
	local existing = screen:FindFirstChild(GUI_NAME)
	local found = if existing then existing:FindFirstChild("Name") else nil
	local label: TextLabel
	if found and found:IsA("TextLabel") then
		label = found :: TextLabel
	else
		if existing then
			existing:Destroy()
		end
		local gui = Instance.new("SurfaceGui")
		gui.Name = GUI_NAME
		gui.Face = Enum.NormalId.Front -- the sign's front faces the street
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = PIXELS_PER_STUD
		gui.LightInfluence = 0 -- reads the same at dusk and in shade
		gui.Brightness = 1
		label = line(gui, "Name", 0.08, 0.5, MAX_TEXT)
		local spa = line(gui, "Spa", 0.6, 0.32, SPA_TEXT_SIZE)
		spa.Text = SPA_TEXT
		gui.Parent = screen
	end
	if label.Text ~= text then
		label.Text = text
	end
	local bottom = (label.Parent :: Instance):FindFirstChild("Spa")
	if bottom and bottom:IsA("TextLabel") then
		local spa = bottom :: TextLabel
		local title = titleOf(owner)
		spa.Text = if title then title.name else SPA_TEXT
		spa.TextColor3 = if title then Color3.fromHex(title.color) else INK
	end
	local made = screen:FindFirstChild(GUI_NAME)
	if made and made:IsA("SurfaceGui") then
		local face = LiveFlags.isOn(FACE_FLAG)
		drawHeart(
			made :: SurfaceGui,
			owner ~= nil
				and LiveFlags.isOn(ThankYouRules.FLAG)
				and owner:GetAttribute(ThankYouRules.ATTRIBUTE) == true
		)
		drawFace(made :: SurfaceGui, if face then thumbnailOf(owner) else nil)
		-- (patternLooks) the owner's sign skin, or none
		local skin: unknown = if owner ~= nil
				and (
					LiveFlags.isOn(PatternLookRules.FLAG)
					or LiveFlags.isOn(PatternLookRules.FRONT_FLAG) -- (frontLooks, issue 3033)
				)
			then owner:GetAttribute(PatternLookRules.SIGN_ATTRIBUTE)
			else nil
		SignPattern.draw(made :: SurfaceGui, if type(skin) == "string" then skin else nil)
	end
end

local function clear(screen: BasePart)
	local existing = screen:FindFirstChild(GUI_NAME)
	if existing then
		existing:Destroy()
	end
end

local function refresh()
	local on = LiveFlags.isOn(FLAG)
	local face = LiveFlags.isOn(FACE_FLAG)
	for slot = 1, SpaLayout.PLOT_COUNT do
		local plot = SpaLayout.plotModel(slot)
		local screen = if plot then screenOf(plot) else nil
		if plot then
			fitSign(plot, on and face)
		end
		local owner = if on then ownerOf(slot) else nil
		local function show(board: BasePart?)
			if board == nil then
				return
			end
			if on then
				draw(board, signText(owner), owner)
			else
				clear(board)
			end
		end
		show(screen)
		show(gateScreenOf(slot)) -- the gate name sign on the town ring (issue 2186)
	end
end

local function watch(player: Player)
	local existing: RBXScriptConnection? = watched[player]
	if existing == nil then
		watched[player] =
			player:GetAttributeChangedSignal(SpaLayout.SLOT_ATTRIBUTE):Connect(refresh)
		titleWatched[player] =
			player:GetAttributeChangedSignal(TitleRules.ATTRIBUTE):Connect(refresh)
		heartWatched[player] =
			player:GetAttributeChangedSignal(ThankYouRules.ATTRIBUTE):Connect(refresh)
		patternWatched[player] =
			player:GetAttributeChangedSignal(PatternLookRules.SIGN_ATTRIBUTE):Connect(refresh)
	end
	refresh()
end

refreshFace = refresh

function SpaSignController.Init(_controllers: { [string]: any }) end

function SpaSignController.Start()
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FLAG):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FACE_FLAG)
		:Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TitleRules.FLAG)
		:Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. ThankYouRules.FLAG)
		:Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(SpaLayout.PLACED_ATTRIBUTE):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. PatternLookRules.FLAG)
		:Connect(refresh)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. PatternLookRules.FRONT_FLAG)
		:Connect(refresh)
	-- The street can reach this client a moment after the attribute that says it is placed, and a plot rebuilt or
	-- streamed in late brings its sign face after that: redraw once a sign's Screen shows up.
	local pending = false
	local function refreshSoon()
		if not pending then
			pending = true
			task.defer(function()
				pending = false
				refresh()
			end)
		end
	end
	local function watchPlots(folder: Instance)
		folder.DescendantAdded:Connect(function(descendant: Instance)
			if
				descendant.Name == SCREEN_NAME
				and (
					descendant:FindFirstAncestor(SIGN_NAME) ~= nil
					or descendant:FindFirstAncestor(SpaLayout.RING_NAME) ~= nil
				)
			then
				refreshSoon()
			end
		end)
		refreshSoon()
	end
	Workspace.ChildAdded:Connect(function(child: Instance)
		if child.Name == SpaLayout.PLOTS_FOLDER then
			watchPlots(child)
		end
	end)
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	if plots then
		watchPlots(plots)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(player: Player)
		leaving[player] = true
		local connection: RBXScriptConnection? = watched[player]
		watched[player] = nil
		if connection then
			connection:Disconnect()
		end
		local titleConnection: RBXScriptConnection? = titleWatched[player]
		titleWatched[player] = nil
		if titleConnection then
			titleConnection:Disconnect()
		end
		local heartConnection: RBXScriptConnection? = heartWatched[player]
		heartWatched[player] = nil
		if heartConnection then
			heartConnection:Disconnect()
		end
		local patternConnection: RBXScriptConnection? = patternWatched[player]
		patternWatched[player] = nil
		if patternConnection then
			patternConnection:Disconnect()
		end
		refresh() -- the leaver's sign goes back to the empty text
		task.delay(LEAVING_KEEP, function()
			leaving[player] = nil
		end)
	end)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return SpaSignController
