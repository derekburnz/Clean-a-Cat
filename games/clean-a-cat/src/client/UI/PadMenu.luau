--!strict
-- PadMenu: how a gamepad reaches the HUD's menu buttons (switch padMenu, issue 3264; Derek 2026-12-16: "navigating
-- ui ... should all be easy" on a controller, with "button guides based on what device they are using"). The quick
-- menu (Shop, Build, Cats and the rest) was reached only with Roblox's own select button, and nothing on the screen
-- said so. While the switch is on and the player's last input was a gamepad:
--   * a small guide sits under the quick menu: the select button's picture, as the player's own controller draws it
--     (UI/PadKey), and the word "Menu"; it hides while a window is open, during a wash and once a button is selected;
--   * the select button puts the gold ring on the quick menu's first button (Shop, else the first one showing),
--     never on a Robux offer, and a second press lets go again.
-- (switch padClear, issue 3882: in Studio's controller emulator the select button lit the Quick Wash timer, Invite or
-- Drop) Roblox picks a button of its own on that press (GuiService.AutoSelectGuiEnabled), which wins whenever ours is
-- not bound: the press that wakes the controller, or any after the mouse moved. So ours is bound whenever the menu can
-- be reached, whatever the last input was; Roblox's own pick is off meanwhile once a gamepad is there (a keyboard alone
-- keeps its backslash); and a ring outside the quick menu moves onto it, where a second press lets go.
-- (switch padClaim, issue 4379) while a finished quest waits for its Claim the press rings the goal card first and the
-- next one goes on to the menu; the guide under the menu waits, as the picture is on the Claim (HUD/QuestTracker).
-- (switch padGiveUp, issue 4418) in a wash the quick menu is away and the press rings Give up (HUD/GiveUpButton), which
-- wears the picture itself; a second press lets go.
-- (switch padLetGo, issue 4421) while a HUD button is ringed the stick moves the ring and not the player, and B did
-- nothing: B lets go too, where the select button works. The recap's Claim keeps its ring, as it is the only way on.
-- (switch padLead, issue 5124) while the yellow arrow (UI/GuideArrow) points at a HUD button (Helpers on "Hire Jo") the
-- press rings that button first, and its picture sits on the button itself, turning to A once it is ringed.
-- (switch padTidy, issue 5132) while the wash hand shows (Spa/PadCursor) there is no guide and the press rings nothing: in
-- the first wash, with no Give up button yet, the guide lay on the first step of the wash.
-- Mouse and touch never see it, and with the switch off the select button is Roblox's own as before. Client only.
--
--   PadMenu.start(playerGui, windowOpen)   windowOpen(): a window shows now (UI/GamepadNav)
--   PadMenu.sync()                         look again (a window opened or closed)
--   PadMenu.first() -> GuiObject?          the button the select button picks (the UI gate reads it)
--   PadMenu.lead() -> GuiButton?           (padLead) the HUD button the yellow arrow points at, when it can be ringed
--   PadMenu.press() -> boolean             the select button went down; false when there is nothing to pick
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local GiveUpButton = require(script.Parent:WaitForChild("HUD"):WaitForChild("GiveUpButton"))
local GuideArrow = require(script.Parent:WaitForChild("GuideArrow"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local PadKey = require(script.Parent:WaitForChild("PadKey"))
local QuestTracker = require(script.Parent:WaitForChild("HUD"):WaitForChild("QuestTracker"))
local SideButtons = require(script.Parent:WaitForChild("HUD"):WaitForChild("SideButtons"))

local PadMenu = {}

PadMenu.FLAG = "padMenu"
PadMenu.CLEAR_FLAG = "padClear"
PadMenu.KEY = Enum.KeyCode.ButtonSelect
PadMenu.ACTION = "CleanACat_PadMenu"
PadMenu.LET_GO_FLAG = "padLetGo"
PadMenu.LET_GO_ACTION = "CleanACat_PadLetGo"
PadMenu.LEAD_FLAG = "padLead"
PadMenu.TIDY_FLAG = "padTidy"
PadMenu.LEAD_EVERY = 0.2 -- seconds between looks at where the arrow is; it tells nobody when it moves
PadMenu.LEAD_ORDER = 7 -- over the light round the arrow's button (UI/HireSpot, 6), under every window
-- design px the picture stands out past the button's side; up and down it stays inside, off the caption over it
PadMenu.LEAD_OUT = Vector2.new(6, -2)
PadMenu.WORD = "Menu"
PadMenu.KEY_SIZE = 30 -- design px
PadMenu.TEXT = 22 -- design px
PadMenu.GAP = 6 -- real px between the quick menu and the guide under it
-- the quick menu's buttons in the order tried for the first pick; none of them is a Robux offer
PadMenu.ORDER = { "Shop", "Build", "Pets", "Helpers", "Quests", "Daily", "Settings" }
-- ContextActionService.High is 2000: ahead of Roblox's own use of the select button
PadMenu.PRIORITY = Enum.ContextActionPriority.High.Value + 5
-- under Suds's bubble (High + 5) and an open window (High + 10): their B comes first
PadMenu.LET_GO_PRIORITY = Enum.ContextActionPriority.High.Value + 2

local layer: ScreenGui? = nil
local guide: Frame? = nil
local guideScale: UIScale? = nil
local menu: GuiObject? = nil -- the quick menu's frame (HUD/SideButtons)
local isWindowOpen: () -> boolean = function()
	return false
end
local bound = false
local padSeen = false -- (padClear) a gamepad was used since the join
local tag: { layer: ScreenGui, view: Frame, press: Frame, scale: UIScale, box: Frame }? = nil -- (padLead)
local watching = false -- (padLead) the arrow is looked at
local autoWas: boolean? = nil -- (padClear) Roblox's own select button pick before it was turned off

local function wanted(): boolean
	return LiveFlags.isOn(PadMenu.FLAG) and Comfort.input() == Enum.PreferredInput.Gamepad
end

local function showing(button: GuiObject): boolean
	local at: Instance? = button
	while at ~= nil and not at:IsA("PlayerGui") do
		if at:IsA("GuiObject") and not (at :: GuiObject).Visible then
			return false
		end
		if at:IsA("ScreenGui") and not (at :: ScreenGui).Enabled then
			return false
		end
		at = at.Parent
	end
	return at ~= nil
end

function PadMenu.first(): GuiObject?
	for _, window in PadMenu.ORDER do
		local button = SideButtons.find(window)
		if button and button.Selectable and showing(button) then
			return button
		end
	end
	return nil
end

function PadMenu.lead(): GuiButton?
	if not LiveFlags.isOn(PadMenu.LEAD_FLAG) then
		return nil
	end
	local lit = GuideArrow.pointed()
	if lit == nil or not lit:IsA("GuiButton") then
		return nil
	end
	local button = lit :: GuiButton
	if
		not button.Selectable
		or button.Interactable == false
		or button:GetAttribute("RobuxBuy") == true
		or not showing(button)
	then
		return nil
	end
	return button
end

-- (padTidy) a wash is under way: its hand shows
local function washing(): boolean
	local gui = layer and (layer :: ScreenGui).Parent
	local hand = if gui then gui:FindFirstChild("CleanACat_PadCursor") else nil
	return hand ~= nil and (hand :: ScreenGui).Enabled and LiveFlags.isOn(PadMenu.TIDY_FLAG)
end

-- whether a press lets go of `at` rather than moving onto the menu
local function letsGo(at: GuiObject): boolean
	if not LiveFlags.isOn(PadMenu.CLEAR_FLAG) then
		return true
	end
	local row = menu
	return at == PadMenu.first() or (row ~= nil and at:IsDescendantOf(row))
end

function PadMenu.press(): boolean
	local at = GuiService.SelectedObject
	local giveUp = GiveUpButton.padTap()
	if giveUp ~= nil then
		GuiService.SelectedObject = if at == giveUp then nil else giveUp
		return true
	end
	local claim = QuestTracker.claimTap()
	if claim ~= nil and at == nil then
		GuiService.SelectedObject = claim
		return true
	end
	if at == nil and washing() then
		return false
	end
	local led = PadMenu.lead()
	if led ~= nil and at == nil then
		GuiService.SelectedObject = led
		return true
	end
	if at ~= nil and at ~= claim and letsGo(at) then
		GuiService.SelectedObject = nil -- a second press lets go
		return true
	end
	local first = PadMenu.first()
	if first == nil then
		return false
	end
	GuiService.SelectedObject = first
	return true
end

local function press(
	_action: string,
	state: Enum.UserInputState,
	_input: InputObject
): Enum.ContextActionResult
	if state ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	return if PadMenu.press() then Enum.ContextActionResult.Sink else Enum.ContextActionResult.Pass
end

local function letGo(
	_action: string,
	state: Enum.UserInputState,
	_input: InputObject
): Enum.ContextActionResult
	local at = GuiService.SelectedObject
	if
		state ~= Enum.UserInputState.Begin
		or at == nil
		or not LiveFlags.isOn(PadMenu.LET_GO_FLAG)
		or at:FindFirstAncestor("Recap") ~= nil
	then
		return Enum.ContextActionResult.Pass
	end
	GuiService.SelectedObject = nil
	return Enum.ContextActionResult.Sink
end

-- (padClear) Roblox's own pick on the select button: off while `ours` is true, else as it was
local function ownPick(ours: boolean)
	if ours and autoWas == nil then
		autoWas = GuiService.AutoSelectGuiEnabled
		GuiService.AutoSelectGuiEnabled = false
	elseif not ours and autoWas ~= nil then
		GuiService.AutoSelectGuiEnabled = autoWas
		autoWas = nil
	end
end

local function bind(want: boolean)
	if want == bound then
		return
	end
	bound = want
	if want then
		ContextActionService:BindActionAtPriority(
			PadMenu.ACTION,
			press,
			false,
			PadMenu.PRIORITY,
			PadMenu.KEY
		)
		ContextActionService:BindActionAtPriority(
			PadMenu.LET_GO_ACTION,
			letGo,
			false,
			PadMenu.LET_GO_PRIORITY,
			Enum.KeyCode.ButtonB
		)
	else
		ContextActionService:UnbindAction(PadMenu.LET_GO_ACTION)
		ContextActionService:UnbindAction(PadMenu.ACTION)
	end
end

-- (padLead) The picture on the arrow's button `lit`: the select button's, or A once it is ringed. It stands on the first
-- corner clear of the arrow, the two over the caption last. nil takes it away.
local function drawLead(lit: GuiButton?, ringed: boolean)
	local t = tag
	if t == nil then
		return
	end
	t.layer.Enabled = lit ~= nil
	if lit == nil then
		return
	end
	t.view.Visible = not ringed
	t.press.Visible = ringed
	local screen = Kit.screenScale()
	t.scale.Scale = screen
	local key = Vector2.new(
		if ringed then t.press.Size.X.Offset else t.view.Size.X.Offset,
		PadMenu.KEY_SIZE
	) * screen
	local out = PadMenu.LEAD_OUT * screen
	local from = lit.AbsolutePosition - out
	local to = lit.AbsolutePosition + lit.AbsoluteSize + out - key
	local pointer = t.layer.Parent and t.layer.Parent:FindFirstChild("CleanACat_GuideArrow")
	local arrow = if pointer then pointer:FindFirstChild("Arrow") else nil
	local spot = from
	for _, corner in { from, Vector2.new(to.X, from.Y), to, Vector2.new(from.X, to.Y) } do
		local covered = false
		if arrow and arrow:IsA("Frame") and arrow.Visible then
			local low, high = arrow.AbsolutePosition, arrow.AbsolutePosition + arrow.AbsoluteSize
			covered = corner.X < high.X
				and corner.X + key.X > low.X
				and corner.Y < high.Y
				and corner.Y + key.Y > low.Y
		end
		if not covered then
			spot = corner
			break
		end
	end
	spot -= t.layer.AbsolutePosition -- beside a notch the layer does not start at 0
	t.box.Position = UDim2.fromOffset(math.max(spot.X, 0), math.max(spot.Y, 0))
end

-- (padLead) looks at the arrow again and again while a gamepad is in use and no window is open
local function watch()
	if watching or not wanted() or not LiveFlags.isOn(PadMenu.LEAD_FLAG) then
		return
	end
	watching = true
	task.spawn(function()
		while wanted() and LiveFlags.isOn(PadMenu.LEAD_FLAG) and not isWindowOpen() do
			PadMenu.sync()
			task.wait(PadMenu.LEAD_EVERY)
		end
		watching = false
	end)
end

function PadMenu.sync()
	local made, box, scale = layer, guide, guideScale
	if made == nil or box == nil or scale == nil then
		return
	end
	local row = menu
	if row == nil or row.Parent == nil then
		local found = made.Parent and made.Parent:FindFirstChild("SideButtons", true)
		row = if found and found:IsA("GuiObject") then found :: GuiObject else nil
		menu = row
		if row then
			row:GetPropertyChangedSignal("AbsolutePosition"):Connect(PadMenu.sync)
			row:GetPropertyChangedSignal("AbsoluteSize"):Connect(PadMenu.sync)
			row:GetPropertyChangedSignal("Visible"):Connect(PadMenu.sync)
		end
	end
	-- the select button works whenever the menu can be reached; the guide also goes once a button is selected
	local pad = wanted()
	padSeen = padSeen or pad
	local clear = LiveFlags.isOn(PadMenu.CLEAR_FLAG) and LiveFlags.isOn(PadMenu.FLAG)
	local giveUp = GiveUpButton.padTap() ~= nil
	local led = if pad and not isWindowOpen() and not giveUp then PadMenu.lead() else nil
	local reach = (pad or clear)
		and not isWindowOpen()
		and (giveUp or led ~= nil or (not SideButtons.isAside() and PadMenu.first() ~= nil))
	bind(reach)
	ownPick(reach and clear and (padSeen or UserInputService.GamepadEnabled))
	local claims = QuestTracker.claimTap() ~= nil
	local at = GuiService.SelectedObject
	drawLead(if not claims and (at == nil or at == led) then led else nil, at ~= nil)
	watch()
	local hand = washing()
	local show = reach
		and not hand
		and led == nil
		and pad
		and not giveUp
		and at == nil
		and row ~= nil
		and not claims
	made.Enabled = show
	if not show or row == nil then
		return
	end
	local over = row :: GuiObject
	scale.Scale = Kit.screenScale()
	-- under the quick menu's lower left corner: the menu starts right under Roblox's top bar, so nothing fits over it
	local at0 = over.AbsolutePosition - made.AbsolutePosition -- beside a notch the layer does not start at 0
	box.Position = UDim2.fromOffset(at0.X, at0.Y + over.AbsoluteSize.Y + PadMenu.GAP)
end

function PadMenu.start(playerGui: PlayerGui, windowOpen: () -> boolean)
	if layer then
		return
	end
	isWindowOpen = windowOpen
	local made = Instance.new("ScreenGui")
	made.Name = "CleanACat_PadMenu"
	made.ResetOnSpawn = false
	made.IgnoreGuiInset = false -- the HUD's own space, so the quick menu's AbsolutePosition is this layer's
	made.DisplayOrder = 0 -- with the HUD, under every window
	made.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	made.Enabled = false
	local box = Instance.new("Frame")
	box.Name = "Guide"
	box.BackgroundTransparency = 1
	box.AutomaticSize = Enum.AutomaticSize.XY
	box.Size = UDim2.fromOffset(0, 0)
	box.Active = false
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Padding = UDim.new(0, 6)
	row.Parent = box
	local key = PadKey.new(PadMenu.KEY, PadMenu.KEY_SIZE, "KeyMenu")
	key.LayoutOrder = 1
	key.Parent = box
	local word = Kit.outlined("Word", box)
	word.Text = PadMenu.WORD
	word.TextSize = PadMenu.TEXT
	word.LayoutOrder = 2
	local scale = Instance.new("UIScale")
	scale.Parent = box
	box.Parent = made
	made.Parent = playerGui
	layer, guide, guideScale = made, box, scale

	-- (padLead) the picture on the arrow's button, in its own layer over the light round it
	local over = Instance.new("ScreenGui")
	over.Name = "CleanACat_PadLead"
	over.ResetOnSpawn = false
	over.IgnoreGuiInset = false
	over.DisplayOrder = PadMenu.LEAD_ORDER
	over.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	over.Enabled = false
	local holder = Instance.new("Frame")
	holder.Name = "Tag"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(PadMenu.KEY_SIZE, PadMenu.KEY_SIZE)
	holder.Active = false
	local holderScale = Instance.new("UIScale")
	holderScale.Parent = holder
	local view = PadKey.new(PadMenu.KEY, PadMenu.KEY_SIZE, "KeyLead")
	view.Parent = holder
	local press = PadKey.new(Enum.KeyCode.ButtonA, PadMenu.KEY_SIZE, "KeyPress")
	press.Visible = false
	press.Parent = holder
	holder.Parent = over
	over.Parent = playerGui
	tag = { layer = over, view = view, press = press, scale = holderScale, box = holder }

	Comfort.onInputChanged(PadMenu.sync)
	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(PadMenu.sync)
	for _, flag in { PadMenu.FLAG, PadMenu.CLEAR_FLAG, PadMenu.LEAD_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(PadMenu.sync)
	end
	UserInputService:GetPropertyChangedSignal("GamepadEnabled"):Connect(PadMenu.sync)
	SideButtons.onChanged(PadMenu.sync)
	-- (padTidy) the wash hand's layer is made at the first wash and comes and goes with the hand
	local function follow(gui: Instance)
		if gui.Name == "CleanACat_PadCursor" and gui:IsA("ScreenGui") then
			gui:GetPropertyChangedSignal("Enabled"):Connect(PadMenu.sync)
			PadMenu.sync()
		end
	end
	playerGui.ChildAdded:Connect(follow)
	for _, gui in playerGui:GetChildren() do
		follow(gui)
	end
	QuestTracker.onClaimWaits(PadMenu.sync)
	GiveUpButton.onChanged(PadMenu.sync)
	box:GetPropertyChangedSignal("AbsoluteSize"):Connect(PadMenu.sync)
	PadMenu.sync()
end

return PadMenu
