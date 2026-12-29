--!strict
-- CrateController: a crate the player holds, on their own plot (CrateRules, issues 511 and 512). While the save holds a
-- crate (the server's Crates_<kind> Player attributes), Model-Agent's CleanACat_Prop_PetCrate stands on the Crate spot
-- with its chance list over it: every pet with its percent and boost, adding to 100, from CrateRules.odds (the list the
-- server rolls from), and the line that doubles are kept and three fuse into a star up. The list shows the whole time
-- the crate is there, before any open. The player opens it with their own tap on the prompt; the server rolls the pet
-- (CrateOpened), the lid opens the same every time and the pet appears on the crate's PetSeat, then joins the player.
-- With the switch crateWindow on, the chance list moves into Design-Agent's crate window (UI/CrateWindow): the tap
-- reads "Look inside" and fires CrateController.lookInside(kind) for CrateWindowController, and the window's Open crate
-- sends the open. With it off, the placeholder list stands over the crate and the tap opens it, as before.
-- Fires Moments CrateDropped, CrateOpened and PetRevealed for the motion and sound lanes.
-- Behind the LiveFlags switch `pets`.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local CrateLineRules = require(Shared:WaitForChild("CrateLineRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))
local DecorCrateRules = require(Shared:WaitForChild("DecorCrateRules"))
local GiftOnceRules = require(Shared:WaitForChild("GiftOnceRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Moments = require(Shared:WaitForChild("Moments"))
local PlainWordsRules = require(Shared:WaitForChild("PlainWordsRules"))
local Products = require(Shared:WaitForChild("Products"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local RollRules = require(Shared:WaitForChild("RollRules"))
local Signal = require(Shared:WaitForChild("Signal"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
local DeviceWords = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("DeviceWords"))
local PetRoll = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("PetRoll"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))

local WINDOW_FLAG = "crateWindow"
-- (crateMenu, issue 1518) no crate in the spa: a "!" on Pets and the Pets window's crates row (CrateViewRules)
local MENU_FLAG = CrateViewRules.MENU_FLAG

-- The crate's name on its board and its prompt: the Bubble, Garden and Royal Crates with their switches (issue
-- 1892), else the names these always had.
local function crateName(kind: string): string
	return if kind == "star" then CrateViewRules.title(kind) else CrateRules.nameOf(kind)
end
local FIRST_LINE = require(Shared:WaitForChild("ToastRules")).FIRST_CRATE
local CORNER_FLAG = "crateCorner" -- issue 1246: the held crate waits against the side wall
-- (switch crateRug, issue 1246) Model-Agent's corner set under a held crate at SpotCrateCorner: a rug with paw prints
-- and two starred posts with bunting behind it. Its pivot is the crate's, so it takes the crate's own CFrame. It comes
-- and goes with the crate, and nothing in it collides or catches a ray.
local RUG_FLAG = "crateRug"
local RUG_ASSET = "CleanACat_Prop_CrateCorner"
local TIP_FLAG = "crateTip" -- issue 1246: the first crate ever shows an arrow and a line saying what to do
local CRATE_ASSET = "CleanACat_Prop_PetCrate"
local GIFT_ASSET = "CleanACat_Prop_GiftCrate"
local NAME = "CleanACat_HeldCrate"
local REVEAL_SECONDS = 3 -- the pet stays on the crate this long before it goes to the player
local PROMPT_REACH = 10

local CrateController = {}

-- (kind) when the player taps the crate while the crate window is on (CrateWindowController opens the window).
CrateController.lookInside = Signal.new() :: Signal.Signal<string>
-- (crateShelf, issue 2622) when the Pets window's crates row is tapped while the Crates window is on
-- (CrateShelfController opens it: one card per crate, each with its own Open).
CrateController.openShelf = Signal.new() :: Signal.Signal<()>
local SHELF_FLAG = "crateShelf"

local function shelfOn(): boolean
	return LiveFlags.isOn(SHELF_FLAG) and LiveFlags.isOn(WINDOW_FLAG)
end

local askedAt: number? = nil -- (crateOneTap) when an ask to open was sent, until its answer (os.clock)

-- Asks the server to open a crate of `kind`: every Open in every window comes here. (crateOneTap, issue 4430) One at a
-- time: a second tap before the answer, or while a roll plays, opens nothing.
function CrateController.ask(kind: string)
	local CrateTapRules = require(Shared:WaitForChild("CrateTapRules"))
	if LiveFlags.isOn(CrateTapRules.FLAG) then
		local now = os.clock()
		if not CrateTapRules.may(askedAt, now, PetRoll.isPlaying()) then
			return
		end
		askedAt = now
	end
	Remotes.event("RequestOpenCrate"):FireServer(kind)
end

-- (crateShelf) the roll's title names the crate being opened: "Opening Garden Crate"
local function rollTitle(rawKind: unknown): string?
	if not LiveFlags.isOn(SHELF_FLAG) or type(rawKind) ~= "string" then
		return nil
	end
	return require(Shared:WaitForChild("CrateShelfRules")).rollTitle(rawKind)
end

local crate: Model? = nil
local rug: Model? = nil -- (crateRug) the corner set under the crate shown now
local shownKind: string? = nil
local lastCount = 0
local lastKinds: CrateLineRules.Counts = {} -- (crateLineRight) the same count, kind by kind
local busy = false
local petCount: number? = nil -- pets the server last said the player owns (the Pets remote); nil before it says
local joinCount: number? = nil -- the first count this session: the pets owned before any crate opened here
local rolled = 0 -- (petRoll) rolls played this session
local giftCrateAt: number? = nil -- (giftOnce) when a gift roll last gave this player a crate (os.clock)

-- (giftOnce) Hears each gift that gave a crate (its roll pop-up shows it). Hooked once, from the first draw with the
-- switch on, so with the switch off nothing is connected.
local giftHooked = false

local function hearGifts()
	if giftHooked or not LiveFlags.isOn(GiftOnceRules.FLAG) then
		return
	end
	giftHooked = true
	task.spawn(function()
		local TownGiftRules = require(Shared:WaitForChild("TownGiftRules"))
		Remotes.event(TownGiftRules.REMOTE).OnClientEvent:Connect(function(rawId: unknown)
			local reward = TownGiftRules.byId(rawId)
			if reward ~= nil and reward.crate ~= nil then
				giftCrateAt = os.clock()
			end
		end)
	end)
end

-- (cratePopOnce, issue 4137) when the last claim notice that named a crate came (the Daily card's "Day 1: Royal
-- Crate!"): its pop up already showed the first crate, so the first crate's line stays away
local crateClaimAt = -math.huge
-- (visitorPopOnce, issue 4281) the same for a special visitor's notice ("Sherbet left you a crate!")
local visitorCrateAt = -math.huge
-- (crateOneLine, issue 4364) the same for any big notice that gives a crate, whoever gave it
local crateNoticeAt = -math.huge

-- The crates held now, by kind.
local function heldKinds(): CrateLineRules.Counts
	local out: CrateLineRules.Counts = {}
	for _, kind in CrateRules.KINDS do
		local count = Players.LocalPlayer:GetAttribute(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind)
		if type(count) == "number" and count > 0 then
			out[kind] = count
		end
	end
	return out
end

-- (crateLineRight, issue 4947) The crates that came and are not told yet. They wait while the Shop is open, where a
-- code's answer stands, and then until no window is: closing it for Pets is not a free screen.
local untold: CrateLineRules.Counts = {}
local shopHeld = false

local function tellCrates()
	if next(untold) == nil then
		return
	end
	if UI.isOpen("Shop") or (shopHeld and UI.anyWindowOpen()) then
		shopHeld = true
		return -- told once the last window shuts (Start)
	end
	shopHeld = false
	local came = untold
	untold = {}
	-- a crate opened meanwhile: the player knows where they are
	local line = if petCount == 0 and rolled == 0
		then CrateLineRules.line(came, heldKinds())
		else nil
	if line then
		UI.toast(line.text, "info", CrateRules.icon(line.kind))
	end
end

-- The first crate's line, saying where the crate is. It stays away when something else already showed that crate:
-- (giftOnce, issue 4145) a gift's roll pop-up, (cratePopOnce, issue 4137) a claim's prize pop up, (visitorPopOnce,
-- issue 4281) a special visitor's "left you a crate!", or (crateOneLine, issue 4364) any notice giving one. With any of the switches on the line waits a moment first,
-- since the gift's message or the notice may land just after the crate; with all off it shows at once, as before.
-- `came`: (crateLineRight) the crates that came just now, by kind.
local function firstLine(kind: string, came: CrateLineRules.Counts)
	if LiveFlags.isOn("crateNotes") then
		return -- (issue 5137) every crate has its own side note (CrateNoteController)
	end
	local ToastRules = require(Shared:WaitForChild("ToastRules"))
	local icon = CrateRules.icon(kind) -- (popRight) that crate's own picture
	local gift = LiveFlags.isOn(GiftOnceRules.FLAG)
	local claim = LiveFlags.isOn(ToastRules.ONCE_FLAG)
	local visitor = LiveFlags.isOn(ToastRules.VISITOR_FLAG)
	local every = LiveFlags.isOn(ToastRules.LINE_FLAG)
	local right = LiveFlags.isOn(CrateLineRules.FLAG)
	if not (gift or claim or visitor or every or right) then
		UI.toast(FIRST_LINE, "info", icon)
		return
	end
	local pause = math.max(
		if gift then GiftOnceRules.WAIT else 0,
		if claim or visitor or every or right then ToastRules.ONCE_WAIT else 0
	)
	task.delay(pause, function()
		local at = giftCrateAt
		local now = os.clock()
		local fromGift =
			GiftOnceRules.holds(LiveFlags.isOn(GiftOnceRules.FLAG), if at then now - at else nil)
		local due = ToastRules.firstCrateDue(
			now - crateClaimAt,
			LiveFlags.isOn(ToastRules.ONCE_FLAG)
		) and ToastRules.firstCrateDue(
			now - visitorCrateAt,
			LiveFlags.isOn(ToastRules.VISITOR_FLAG)
		) and ToastRules.firstCrateDue(now - crateNoticeAt, LiveFlags.isOn(ToastRules.LINE_FLAG))
		if due and not fromGift then
			if right then
				untold = CrateLineRules.add(untold, came)
				task.defer(tellCrates) -- kinds that came in one step are told in one line
				return
			end
			UI.toast(FIRST_LINE, "info", icon)
		end
	end)
end

-- (crateBuyRow, issue 1801) Whether the Pets window's crates row may show with no crate held: the crate window and
-- the Robux rows are on, the server lets this player buy (PolicyService) and a row's real price is known.
local function canBuy(): boolean
	if
		not (
			LiveFlags.isOn(CrateViewRules.BUY_FLAG)
			and LiveFlags.isOn(CrateRules.FLAG)
			and LiveFlags.isOn(WINDOW_FLAG)
			and LiveFlags.isOn(CrateRules.SHOP_FLAG)
			and Players.LocalPlayer:GetAttribute(CrateRules.SHOP_ATTRIBUTE) == true
		)
	then
		return false
	end
	local rows = CrateViewRules.shopRows(CrateRules.SHOP_KIND, true, function(key: string): unknown
		return ReplicatedStorage:GetAttribute(Products.PRICE_PREFIX .. key)
	end)
	return #rows > 0
end

local function held(): (string?, number)
	local total = 0
	local first: string? = nil
	-- the day 2 crate first: it is the better one
	for index = #CrateRules.KINDS, 1, -1 do
		local kind = CrateRules.KINDS[index]
		local count = Players.LocalPlayer:GetAttribute(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind)
		if type(count) == "number" and count > 0 then
			total += count
			first = first or kind
		end
	end
	return first, total
end

-- (cosmeticCrates, issue 4743) The Cosmetic Crates held, 0 with their switch off.
local function cosmeticHeld(): number
	if not CosmeticCrateRules.on() then
		return 0
	end
	return CosmeticCrateRules.clean(Players.LocalPlayer:GetAttribute(CosmeticCrateRules.ATTRIBUTE))
end

-- (decorRow) The Decor Crates held, 0 with their switch off.
local function decorHeld(): number
	if not LiveFlags.isOn(DecorCrateRules.FLAG) then
		return 0
	end
	return DecorCrateRules.clean(Players.LocalPlayer:GetAttribute(DecorCrateRules.ATTRIBUTE))
end

local function percentText(percent: number): string
	if percent >= 1 and percent % 1 == 0 then
		return `{percent}%`
	end
	return `{math.floor(percent * 10 + 0.5) / 10}%`
end

-- The placeholder chance list over the crate (Design's crate window replaces it).
local function oddsBoard(parent: BasePart, kind: string, count: number)
	local gui = Instance.new("BillboardGui")
	gui.Name = "PH_CrateOdds"
	gui.Size = UDim2.fromOffset(220, 230)
	gui.StudsOffset = Vector3.new(0, 4.2, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 40
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.fromRGB(255, 250, 240)
	frame.BackgroundTransparency = 0.1
	frame.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = frame
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 2)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Parent = frame
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 6)
	pad.Parent = frame
	local lines = {
		`{crateName(kind)} x{count}: what's inside`,
	}
	for _, entry in CrateRules.odds(kind) do
		-- (crateKinds) a Garden or Royal pet's line is its power ("+8% wash"), never "+0%"
		local _, power = CrateViewRules.powerLines(entry.pet, 1)
		table.insert(
			lines,
			`{entry.pet} ({entry.rarity})  {percentText(entry.percent)}  {power or `+{math.floor(
				entry.boost * 100 + 0.5
			)}%`}`
		)
	end
	table.insert(lines, PlainWordsRules.now(CrateRules.ODDS_NOTE))
	local luck = CrateRules.luckLine(kind) -- (crateTypes) the luck counter's rule, so the chances shown stay true
	if luck then
		table.insert(lines, luck)
	end
	for index, line in lines do
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, -12, 0, if index == #lines then 34 else 20)
		label.BackgroundTransparency = 1
		label.Font = if index == 1 then Enum.Font.FredokaOne else Enum.Font.Gotham
		label.TextScaled = true
		label.TextWrapped = true
		label.TextColor3 = Color3.fromRGB(69, 34, 107)
		label.Text = line
		label.LayoutOrder = index
		label.Parent = frame
	end
	gui.Parent = parent
end

local WORDS_NEAR = 20 -- (crateTip) studs from the camera within which the tip's words show

-- (crateTip) The first crate's arrow, words and glow; they go with the crate.
local function firstTip(model: Model, base: BasePart, windowed: boolean)
	local glow = Instance.new("Highlight")
	glow.Name = "FirstCrateGlow"
	glow.FillColor = Color3.fromRGB(255, 214, 51)
	glow.OutlineColor = Color3.fromRGB(255, 214, 51)
	glow.FillTransparency = 0.7
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Parent = model
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Hints")).mark(glow) -- (hintsToggle) off with Hints off
	local gui = Instance.new("BillboardGui")
	gui.Name = "FirstCrateTip"
	gui.Size = UDim2.fromOffset(190, 120) -- narrow, so the HUD's quest tracker never covers its end on a phone (Sync, #1246)
	-- low over the crate and a little to its left (the crate sits on the right wall, so mostly toward the screen middle)
	-- so the quest tracker on the right never covers it (Sync on #1246, iPhone 13 from the counter end)
	gui.StudsOffset = Vector3.new(0, 3, 0)
	gui.SizeOffset = Vector2.new(-0.25, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 200
	local words = Instance.new("TextLabel")
	words.Name = "Words"
	words.Size = UDim2.new(1, 0, 0, 64)
	words.BackgroundColor3 = Color3.fromRGB(255, 246, 236)
	words.TextColor3 = Color3.fromRGB(69, 34, 107)
	words.Font = Enum.Font.FredokaOne
	words.TextScaled = true
	words.TextWrapped = true
	-- (deviceWords, issue 3302) tap reads press on a controller, click with a mouse
	words.Text = DeviceWords.say(
		if windowed
			then "New crate! Walk up and tap Look inside"
			else "New crate! Walk up and tap Open crate"
	)
	words.Parent = gui
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	pad.Parent = words
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = words
	local edge = Instance.new("UIStroke")
	edge.Thickness = 3
	edge.Color = Color3.fromRGB(255, 201, 77)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = words
	local arrow = Instance.new("TextLabel")
	arrow.Name = "Arrow"
	arrow.AnchorPoint = Vector2.new(0.5, 0)
	arrow.Position = UDim2.new(0.5, 0, 0, 66)
	arrow.Size = UDim2.fromOffset(60, 50)
	arrow.BackgroundTransparency = 1
	arrow.TextColor3 = Color3.fromRGB(255, 201, 77)
	arrow.TextStrokeTransparency = 0
	arrow.Font = Enum.Font.FredokaOne
	arrow.TextScaled = true
	arrow.Text = "▼"
	arrow.Parent = gui
	gui.Parent = base
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Hints")).mark(gui) -- (hintsToggle) off with Hints off
	-- the arrow bobs, gently (none with Reduced Motion: the arrow just waits)
	local started = os.clock()
	local bob: RBXScriptConnection
	bob = RunService.RenderStepped:Connect(function()
		if gui.Parent == nil then
			bob:Disconnect()
			return
		end
		-- from afar only the arrow and the glow show: the words come within WORDS_NEAR studs, where the crate is big
		-- in the middle of the screen and no HUD piece covers them (Sync on #1246, the counter end on an iPhone 13)
		local camera = workspace.CurrentCamera
		if camera then
			words.Visible = (camera.CFrame.Position - base.Position).Magnitude <= WORDS_NEAR
		end
		local still = Comfort.reducedMotion()
		local lift = if still
			then 0
			else math.abs(math.sin((os.clock() - started) * math.pi * 1.4)) * 10
		arrow.Position = UDim2.new(0.5, 0, 0, 66 - lift)
	end)
end

local function clear()
	local old = crate
	crate = nil
	shownKind = nil
	if old then
		old:Destroy()
	end
	local oldRug = rug
	rug = nil
	if oldRug then
		oldRug:Destroy()
	end
end

-- (crateRug) Model-Agent's corner set at `at`, the crate's own spot, or nothing when the model is not in.
local function placeRug(at: CFrame)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets then assets:FindFirstChild(RUG_ASSET) else nil
	if not (asset and asset:IsA("Model")) then
		return
	end
	local made = (asset :: Model):Clone() :: Model
	for _, part in made:GetDescendants() do
		if part:IsA("BasePart") then
			local p = part :: BasePart
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		end
	end
	made:PivotTo(at)
	made.Parent = Workspace
	rug = made
end

local function draw()
	local kind, count = held()
	if busy then
		return
	end
	local menu = LiveFlags.isOn(MENU_FLAG) and LiveFlags.isOn(CrateRules.FLAG)
	if menu then
		hearGifts() -- (giftOnce)
	end
	-- (decorRow, issue 4523) the row and its "!" count Decor Crates too: the Crates window it opens holds them
	local rowKind, rowCount = kind, count
	if menu and shelfOn() then
		rowKind, rowCount = CosmeticCrateRules.withRow(rowKind, rowCount, cosmeticHeld())
	end
	if menu and shelfOn() and LiveFlags.isOn(DecorCrateRules.ROW_FLAG) then
		rowKind, rowCount = DecorCrateRules.withRow(rowKind, rowCount, decorHeld())
	end
	UI.setSideAlert("Pets", menu and rowKind ~= nil)
	UI.setPetCrates(CrateViewRules.petsRow(menu, rowKind, rowCount, canBuy()))
	if menu then
		-- (crateMenu) nothing on the plot; the first crate ever gets one line saying where it is (no window opens)
		if kind ~= nil and count > lastCount and petCount == 0 and rolled == 0 then
			firstLine(kind, CrateLineRules.risen(lastKinds, heldKinds()))
		end
		clear()
		lastCount = count
		lastKinds = heldKinds()
		return
	end
	if not LiveFlags.isOn(CrateRules.FLAG) or kind == nil or SpaLayout.slotOf() == nil then
		clear()
		lastCount = count
		lastKinds = heldKinds()
		return
	end
	local rose = count > lastCount
	lastCount = count
	lastKinds = heldKinds()
	local windowed = LiveFlags.isOn(WINDOW_FLAG)
	if crate and shownKind == kind and not rose and crate:GetAttribute("Windowed") == windowed then
		return
	end
	clear()
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	-- (giftCrate, issue 859) the gift crate is Model-Agent's own ribboned crate, the pet crate while it is missing
	local gift = if assets and kind == CrateRules.GIFT_KIND
		then assets:FindFirstChild(GIFT_ASSET)
		else nil
	local asset = if gift then gift elseif assets then assets:FindFirstChild(CRATE_ASSET) else nil
	local model: Model
	if asset and asset:IsA("Model") then
		model = (asset :: Model):Clone() :: Model
	else
		model = Instance.new("Model")
		local box = Instance.new("Part")
		box.Name = "PH_Crate"
		box.Size = Vector3.new(2, 2, 2)
		box.Color = Color3.fromRGB(255, 205, 120)
		box.Parent = model
		model.PrimaryPart = box
	end
	model.Name = NAME
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			(part :: BasePart).Anchored = true
		end
	end
	-- (crateCorner, issue 1246) against the side wall, out of the middle of the spa
	local corner = LiveFlags.isOn(CORNER_FLAG)
	local spotName = if corner then "SpotCrateCorner" else "Crate"
	model:PivotTo(SpaLayout.spot(spotName) * CFrame.new(0, if asset then 0 else 1, 0))
	if corner and LiveFlags.isOn(RUG_FLAG) then
		placeRug(SpaLayout.spot(spotName))
	end
	local base = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if base then
		if not windowed then
			oddsBoard(base :: BasePart, kind, count)
		end
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = if windowed then "Look inside" else "Open crate"
		prompt.ObjectText = crateName(kind)
		prompt.HoldDuration = 0
		-- its own key, so it never takes E from the door's Take cat or the Tools board's prompts (bug hunt B7, #648)
		prompt.KeyboardKeyCode = Enum.KeyCode.R
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
		prompt.MaxActivationDistance = PROMPT_REACH
		prompt.RequiresLineOfSight = false
		prompt.Triggered:Connect(function()
			if busy then
				return
			end
			if LiveFlags.isOn(WINDOW_FLAG) then
				CrateController.lookInside:Fire(kind)
			else
				CrateController.ask(kind)
			end
		end)
		prompt.Parent = base
	end
	model:SetAttribute("Windowed", windowed)
	if base and LiveFlags.isOn(TIP_FLAG) and petCount == 0 and rolled == 0 then
		-- (crateTip, issue 1246) the first crate ever: a gold arrow and words over it, seen from across the spa, and a
		-- gold glow on the crate, until it is opened
		firstTip(model, base :: BasePart, windowed)
	end
	model.Parent = Workspace
	crate = model
	shownKind = kind
	if rose then
		Moments.CrateDropped:Fire(model)
	end
end

local function petModel(kind: string, star: number): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets then assets:FindFirstChild(`CleanACat_Pet_{kind}`) else nil
	if not (asset and asset:IsA("Model")) then
		return nil
	end
	local pet = (asset :: Model):Clone() :: Model
	for _, piece in pet:GetDescendants() do
		local level = piece:GetAttribute("StarLevel")
		if piece:IsA("Model") and type(level) == "number" and level > star then
			piece:Destroy()
		elseif piece:IsA("BasePart") then
			local part = piece :: BasePart
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
		end
	end
	return pet
end

local reveal: (rawKind: unknown, rawPet: unknown) -> ()

-- (petRoll, issue 1246) the side scrolling roll plays first, landing on the pet the server picked; then the lid opens
-- and the pet shows as before. The first opening (no pets owned before it) cannot be skipped.
local function onOpened(rawKind: unknown, rawPet: unknown)
	askedAt = nil -- (crateOneTap) the answer: the roll starts now
	UI.setOpenedCrate(CrateRules.cleanKind(rawKind)) -- (popRight) the pet card draws this crate
	local kind = if type(rawPet) == "table" then (rawPet :: any).kind else nil
	if crate == nil and LiveFlags.isOn(MENU_FLAG) then
		-- (crateMenu) no crate on the plot: the roll plays over the screen, and the server's notice shows the pet
		if
			LiveFlags.isOn(RollRules.FLAG)
			and type(kind) == "string"
			and CrateRules.rarityOf(kind) ~= nil
		then
			local strip = RollRules.strip(
				CrateRules.cleanKind(rawKind) or "normal",
				kind,
				function(): number
					return math.random()
				end
			)
			local before = RollRules.before(joinCount, rolled)
			rolled += 1
			PetRoll.play(strip, RollRules.canSkip(before), function() end, rollTitle(rawKind))
		else
			rolled += 1
		end
		draw()
		return
	end
	if
		LiveFlags.isOn(RollRules.FLAG)
		and crate ~= nil
		and type(kind) == "string"
		and CrateRules.rarityOf(kind) ~= nil
	then
		busy = true
		local strip = RollRules.strip(
			CrateRules.cleanKind(rawKind) or "normal",
			kind,
			function(): number
				return math.random()
			end
		)
		-- the first crate ever (no pets at join and no roll yet this session) cannot be skipped; the Pets message
		-- with the new pet can come before or after this one, so the live count is not used here (Sync, #1246)
		local before = RollRules.before(joinCount, rolled)
		rolled += 1
		PetRoll.play(strip, RollRules.canSkip(before), function()
			reveal(rawKind, rawPet)
		end, rollTitle(rawKind))
		return
	end
	reveal(rawKind, rawPet)
end

function reveal(_rawKind: unknown, rawPet: unknown)
	local open = crate
	if type(rawPet) ~= "table" or open == nil then
		draw()
		return
	end
	local kind = (rawPet :: any).kind
	local star = (rawPet :: any).star
	if type(kind) ~= "string" or CrateRules.rarityOf(kind) == nil or type(star) ~= "number" then
		draw()
		return
	end
	busy = true
	Moments.CrateOpened:Fire(open)
	local seat = open:FindFirstChild("PetSeat", true)
	local pet = petModel(kind, star)
	if pet then
		local scale = pet:GetAttribute("PetScale")
		pet:ScaleTo(if type(scale) == "number" and scale > 0 then scale else 0.7)
		pet:PivotTo(
			if seat and seat:IsA("Attachment")
				then (seat :: Attachment).WorldCFrame
				else open:GetPivot()
		)
		pet.Parent = Workspace
		Moments.PetRevealed:Fire(pet)
	end
	task.delay(REVEAL_SECONDS, function()
		if pet then
			pet:Destroy()
		end
		busy = false
		clear()
		draw()
	end)
end

function CrateController.Init(_controllers: { [string]: any })
	-- in Init, before any controller's Start, so the join's own Pets message is never missed
	Remotes.event("Pets").OnClientEvent:Connect(function(raw: unknown)
		if type(raw) == "table" then
			-- every update counts, busy or not, so the first crate tip never comes back once a pet is owned
			petCount = #(raw :: { any })
			if joinCount == nil then
				joinCount = petCount
			end
		end
	end)
end

function CrateController.Start()
	-- (cratePopOnce, issue 4137) a claim's notice that names a crate: its pop up shows the crate, so the first crate's
	-- line is not needed on top (firstLine). The same for a special visitor's crate notice (visitorPopOnce, issue
	-- 4281). Only the time is kept; UIController shows the notice.
	Remotes.event("Notice").OnClientEvent:Connect(function(kind: unknown, text: unknown)
		if type(text) ~= "string" then
			return
		end
		local ToastRules = require(Shared:WaitForChild("ToastRules"))
		local BurstRules = require(Shared:WaitForChild("RewardBurstRules"))
		local sort: "info" | "warning" = if kind == "warning" then "warning" else "info"
		if ToastRules.crateClaim(text, sort, BurstRules.isClaim(text, sort, math.huge)) then
			crateClaimAt = os.clock()
		end
		if ToastRules.visitorCrate(text, sort) then
			visitorCrateAt = os.clock()
		end
		if ToastRules.crateNotice(text, sort) then
			crateNoticeAt = os.clock()
		end
	end)
	for _, kind in CrateRules.KINDS do
		Players.LocalPlayer
			:GetAttributeChangedSignal(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind)
			:Connect(draw)
	end
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CrateRules.FLAG)
		:Connect(draw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. WINDOW_FLAG)
		:Connect(draw)
	-- (crateBuyRow) the Pets window's crates row follows what makes a buy row show
	for _, flag in { CrateViewRules.BUY_FLAG, CrateRules.SHOP_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(draw)
	end
	Players.LocalPlayer:GetAttributeChangedSignal(CrateRules.SHOP_ATTRIBUTE):Connect(draw)
	-- (decorRow) the row follows the Decor Crates held and the switches it reads
	Players.LocalPlayer:GetAttributeChangedSignal(DecorCrateRules.ATTRIBUTE):Connect(draw)
	Players.LocalPlayer:GetAttributeChangedSignal(CosmeticCrateRules.ATTRIBUTE):Connect(draw)
	for _, flag in
		{ CosmeticCrateRules.FLAG, DecorCrateRules.FLAG, DecorCrateRules.ROW_FLAG, "crateShelf" }
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(draw)
	end
	for _, key in CrateRules.SHOP_KEYS do
		ReplicatedStorage:GetAttributeChangedSignal(Products.PRICE_PREFIX .. key):Connect(draw)
	end
	-- (crateRug) the corner set comes or goes with the switch, and with crateCorner: the crate is drawn again
	for _, flag in { CORNER_FLAG, RUG_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				if not busy then
					clear()
					draw()
				end
			end)
	end
	Remotes.event("CrateOpened").OnClientEvent:Connect(onOpened)
	-- (crateMenu) the Pets window's crates row opens the crate window, as a tap on the crate does
	UI.onPetCrate(function(kind: string)
		if shelfOn() then
			CrateController.openShelf:Fire() -- (crateShelf) every crate side by side, each with its own Open
			return
		end
		CrateController.lookInside:Fire(kind)
	end)
	-- (crateOpenNow, issue 1941) the row's Open opens one crate at once; the server checks the crate is held
	UI.onPetCrateOpen(function(kind: string)
		if shelfOn() then
			CrateController.openShelf:Fire() -- (crateShelf) the player picks which crate to open
			return
		end
		if not busy then
			CrateController.ask(kind)
		end
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. MENU_FLAG)
		:Connect(function()
			if not busy then
				clear()
				draw()
			end
		end)
	SpaLayout.changed(function()
		clear()
		draw()
	end)
	-- the count held when the game starts is not a new crate: it shows without the drop
	local _, count = held()
	lastCount = count
	lastKinds = heldKinds()
	-- (crateLineRight) the line that waited for the Shop: a moment later, so a window that takes its place is seen
	UI.onWindowsChanged(function(open: boolean)
		if not open then
			task.defer(tellCrates)
		end
	end)
	draw()
end

return CrateController
