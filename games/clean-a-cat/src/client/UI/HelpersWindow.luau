--!strict
-- HelpersWindow: the spa's helpers in one place (issue 526 item 3), behind the live switch helpersWindow with
-- workers, both off by default. Opened only from its HUD button (shown once a helper is hired), never by itself.
--
--   HelpersWindow.build(root)          makes the window once and returns its layer (UI registers "Helpers")
--   HelpersWindow.set(rows, rename, shop)  draws the rows (HelperViewRules.rows); `rename` adds each hired helper's
--                                      Rename button (switch staffRename), `shop` Lou's pass button (switch passes)
--   HelpersWindow.onMode(fn)           fn(id) when a helper's Takes button is pressed
--   HelpersWindow.onLevel(fn)          fn(id) when Level up is pressed
--   HelpersWindow.onRename(fn)         fn(id) when Rename is pressed
--   HelpersWindow.onLook(fn)           fn(id) when a hired helper's outfit button is pressed (switch helperLooks)
--   HelpersWindow.onPass(fn)           fn() when Lou's See the pass is pressed
--   HelpersWindow.setPets(pets, second)  the player's pets (CrateRules.Pet list), for the pet box on each hired row;
--                                      `second` is the Second pet slot pass (helperPetTwo: a second box)
--   HelpersWindow.onPet(fn)            fn(id, index) when a helper's pet box is pressed (UI opens Pets with that slot,
--                                      1 or 2, picked)
--   HelpersWindow.setTub(view)         (helperTabs) the Your tub tab (HelperTabRules.view), nil while there is none
--   HelpersWindow.onTub(fn)            (helperTabs) fn(id) when the Your tub tab's green button is pressed
--   HelpersWindow.choose(name)         (helperTabs) the tab to show (the UI gate's scenes use it)
--
-- With helperTabs on (issue 2218, features/helper-tabs.md) and the Tub look line in the game: two tabs, Helpers and
-- Your tub, in their own row under the band, or inside the band on a short screen (the band grows 10 px, not a row,
-- so three helper rows still fit). The window opens on Helpers every time. Your tub is UI/HelperTubTab. Switch off:
-- no strip and the window exactly as before.
--
-- One row per helper: their round picture, name and level, then Takes: <which waiting cat first> (tap to change),
-- and Level up with its coins; a pencil on the picture renames them. With the switch helperPets (issue 929) a hired
-- row starts its buttons with a pet box: their pet's portrait, or a paw when they have none; pets are given there, not
-- at a prompt in the world. A helper not hired yet shows their price, paid at their pad by
-- the tubs (hiring stays there, so the player sees where they will work); Lou says he comes with his pass. The
-- buttons ask; the row changes only when the server's WorkerLevel_<id> and WorkerMode_<id> come back. UI never
-- fires remotes: HelpersController asks the server.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local HelperLookRules = require(Shared:WaitForChild("HelperLookRules"))
local HelperTabRules = require(Shared:WaitForChild("HelperTabRules"))
local HelperViewRules = require(Shared:WaitForChild("HelperViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PawLess = require(Shared:WaitForChild("PawLess"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local BuyGuard = require(script.Parent:WaitForChild("BuyGuard"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local DeviceWords = require(script.Parent:WaitForChild("DeviceWords"))
local HelperFace = require(script.Parent:WaitForChild("HelperFace"))
local HelperTubTab = require(script.Parent:WaitForChild("HelperTubTab"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local ShortLook = require(script.Parent:WaitForChild("ShortLook"))
local Window = require(script.Parent:WaitForChild("Window"))

local HelpersWindow = {}

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local SOFT_TOP, SOFT_BOTTOM = Color3.fromHex("FFF6EC"), Color3.fromHex("ECDCCA")
local GOLD_TOP, GOLD_BOTTOM = Color3.fromHex("FFE9A8"), Color3.fromHex("FFC94D")
-- (helperShort, issue 3003) a Hire or Level up the player cannot afford yet: the Build window's grey (#825)
local GREY_TOP, GREY_BOTTOM = Color3.fromHex("C9C4CF"), Color3.fromHex("A39DAA")
local WHO_FILL = Color3.fromHex("E8F7FF")
local SCREEN_MARGIN = 64 -- design px kept clear beside the window
local SHORT_SHIFT = 8 -- design px below the middle on a short screen (Window keeps the X clear of the coin pill)
local MIN_TAP = 44 -- real px
local BUTTON_PAD = 28 -- design px of face beside a button's words
local BUTTON_GAP = 14 -- design px between a row's buttons, so Takes and Level up never read as one (issue 929)
local NAME_ROOM = 150 -- design px a name keeps at most before the buttons take two lines each
-- (helperTabs) the tab strip, as the Build window's tabs: the chosen one filled, a dot when there is something to buy
local TAB_ON = Color3.fromHex("45226B")
local DOT = Color3.fromHex("3DBF3F")
local TAB_HIGH = 52 -- design px: the strip's own row on a tall screen
local TAB_TEXT = 20 -- design px
local TAB_GAP = 10 -- design px between the tabs
local BAND_GROW = 10 -- design px the band grows on a short screen to hold the tabs

-- Sizes in design pixels: full, then compact for a short screen (a phone held sideways).
local SIZES = {
	full = {
		width = 900,
		band = 72,
		title = 38,
		badge = 96,
		pad = 18,
		gap = 10,
		rowH = 96,
		who = 68,
		pencil = 26,
		name = 24,
		say = 18,
		button = 56,
		buttonText = 20,
	},
	short = {
		width = 860,
		band = 50, -- a little slimmer than the other windows, so three rows fit under the coin pill (issue 873)
		title = 32,
		badge = 76,
		pad = 8,
		gap = 4,
		rowH = 80,
		who = 64, -- 48 real px at the smallest scale: the Rename tap
		pencil = 24,
		name = 21,
		say = 16,
		button = 52,
		buttonText = 19,
	},
}
type Sizes = typeof(SIZES.full)

type Parts = {
	window: Window.Window,
	pad: UIPadding,
	stack: UIListLayout,
	rowsFrame: Frame,
	tabsRow: Frame, -- (helperTabs) the strip's own row, on a tall screen
	bandTabs: Frame, -- (helperTabs) the strip inside the band, on a short screen
	tubFrame: Frame, -- (helperTabs) the Your tub tab
}

local parts: Parts? = nil
local rows: { HelperViewRules.Row } = {}
local canRename = false
local canShop = false
local modeListeners: { (id: string) -> () } = {}
local levelListeners: { (id: string) -> () } = {}
local renameListeners: { (id: string) -> () } = {}
local lookListeners: { (id: string) -> () } = {}
local passListeners: { () -> () } = {}
local petListeners: { (id: string, index: number) -> () } = {}
local hireListeners: { (id: string) -> () } = {}
local pets: { CrateRules.Pet } = {}
local secondSlot = false -- the Second pet slot pass, for the second pet box (helperPetTwo)
local tubView: HelperTabRules.View? = nil
local tubListeners: { (id: string) -> () } = {}
local chosenTab: string = HelperTabRules.opening()
local focusTub = false -- (helperTabs) the Your tub tab was just picked: the controller's focus goes to its button

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function words(name: string, parent: Instance, size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.INK
	label.TextSize = size
	label.TextXAlignment = Enum.TextXAlignment.Left
	Kit.minText(label)
	label.Parent = parent
	return label
end

local function screenWidth(scale: number): number
	local camera = Workspace.CurrentCamera
	local width = if camera then camera.ViewportSize.X else 1280
	return width / scale
end

-- Design px the words take at `size`.
local TEXT_FLOOR = 19 -- Kit's MIN_TEXT: no text is drawn smaller
local MEASURE_SLACK = 1.08 -- the real font draws a little wider than TextService's guess (issue 698)

-- Design px the words take at `size` (never under the text floor), with room to spare.
local function measure(text: string, size: number): number
	local drawn = math.max(size, TEXT_FLOOR)
	return TextService:GetTextSize(text, drawn, Kit.FONT, Vector2.new(2000, 200)).X * MEASURE_SLACK
end

local function tell(listeners: { (id: string) -> () }, id: string)
	for _, listener in listeners do
		task.spawn(listener, id)
	end
end

-- The Takes button is as wide as its longest words, so it never jumps as the mode changes.
local function modeWidth(s: Sizes): number
	local widest = 0
	for _, mode in WorkerRules.MODES do
		widest = math.max(widest, measure(`Takes: {WorkerRules.MODE_NAMES[mode]}`, s.buttonText))
	end
	return math.ceil(widest) + BUTTON_PAD
end

local function levelWidth(s: Sizes): number
	local widest = 0
	for _, cost in WorkerRules.levelCosts() do
		widest = math.max(widest, measure(`Level up · {cost}`, s.buttonText))
	end
	return math.ceil(widest) + BUTTON_PAD
end

-- The Takes and Level up widths on two lines ("Takes:" over the mode, "Level up" over the coins).
local function narrowModeWidth(s: Sizes): number
	local widest = measure("Takes:", s.buttonText)
	for _, mode in WorkerRules.MODES do
		widest = math.max(widest, measure(WorkerRules.MODE_NAMES[mode], s.buttonText))
	end
	return math.ceil(widest) + BUTTON_PAD
end

local function narrowLevelWidth(s: Sizes): number
	local widest = measure("Level up", s.buttonText)
	for _, cost in WorkerRules.levelCosts() do
		widest = math.max(widest, measure(tostring(cost), s.buttonText))
	end
	return math.ceil(widest) + BUTTON_PAD
end

-- The pet box on a hired row: the pet in their slot `index`, or a paw; a tap opens Pets with that slot picked.
local function petBox(
	row: HelperViewRules.Row,
	index: number,
	pet: CrateRules.Pet?,
	size: number,
	parent: Frame
)
	local box = frame(if index == 1 then "Pet" else `Pet{index}`, parent)
	box.LayoutOrder = index - 2 -- before Takes (1)
	box.Size = UDim2.fromOffset(size, size)
	box.BackgroundTransparency = 0
	box.BackgroundColor3 = Kit.WHITE
	Kit.corner(box, UDim.new(0, 14))
	local boxEdge = Kit.stroke(box, 3)
	boxEdge.Color = if pet then Kit.INK else Kit.INK_SOFT
	if pet then
		local tile = Portraits.draw(pet.kind, CrateRules.rarityOf(pet.kind) or "Common", box, true)
		if LiveFlags.isOn("slotPics") then
			-- (slotPics, issue 1862) the whole square in the pet's rarity colour, not a circle on white
			box.BackgroundColor3 = tile.BackgroundColor3
		end
	else
		local paw = frame("Icon", box)
		paw.AnchorPoint = Vector2.new(0.5, 0.5)
		paw.Position = UDim2.fromScale(0.5, 0.5)
		paw.Size = UDim2.fromScale(0.6, 0.6)
		Icons.draw(PawLess.icon("pet"), paw, true)
		Kit.plusBadge(box)
	end
	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.Text = ""
	tap.BackgroundTransparency = 1
	tap.Size = UDim2.fromScale(1, 1)
	tap.ZIndex = 4
	tap:SetAttribute(
		"Says",
		if pet
			then DeviceWords.say(`{row.name}'s pet {pet.kind}. Tap to change`) -- (deviceWords)
			else `Give {row.name} a pet`
	)
	tap.Parent = box
	tap.Activated:Connect(function()
		for _, listener in petListeners do
			task.spawn(listener, row.id, index)
		end
	end)
end

-- Whether a row shows its pet box, and the pet of its second one: (helperPetTwo, issue 3928) with the Second pet slot
-- pass and a pet in both of the helper's slots.
local function petsOn(row: HelperViewRules.Row): (boolean, CrateRules.Pet?)
	local shown = row.hired
		and LiveFlags.isOn(HelperViewRules.PETS_FLAG)
		and LiveFlags.isOn(CrateRules.FLAG)
	local two = if shown and LiveFlags.isOn(HelperViewRules.PET_TWO_FLAG)
		then HelperViewRules.secondPetOf(row.id, pets, secondSlot)
		else nil
	return shown, two
end

-- On a narrow window (a phone with bigger text) the pet boxes, Takes and Level up leave the name too little room, so
-- Takes and Level up go on two lines each: the name is never cut with "..." (issue 838). A row with two pet boxes
-- does so as soon as its stats would lose the word "speed" (helperPetTwo).
local function needsTwoLines(
	row: HelperViewRules.Row,
	s: Sizes,
	rowW: number,
	buttonH: number
): boolean
	local shown, two = petsOn(row)
	local boxes = if not shown then 0 elseif two then 2 else 1
	local wide = boxes * (buttonH + BUTTON_GAP) + modeWidth(s) + levelWidth(s) + 2 * BUTTON_GAP
	local room = rowW - (s.who + 12 + 4) - wide
	local nameW = math.min(
		math.max(measure(row.name, s.name), measure(HelperViewRules.say(row), s.say)),
		NAME_ROOM
	)
	if room < nameW then
		return true
	end
	if two == nil or not LiveFlags.isOn(HelperViewRules.STATS_FLAG) then
		return false
	end
	local stat = HelperViewRules.statText(row, 2) or ""
	local gain = HelperViewRules.nextText(row, 2) or ""
	return room - 20 < math.max(measure(stat, s.say), measure(gain, s.say))
end

local function drawRow(
	row: HelperViewRules.Row,
	order: number,
	s: Sizes,
	parent: Frame,
	rowW: number,
	allTwo: boolean -- (helperPetTwo) every row's Takes and Level up on two lines, so the buttons line up
)
	local scale = Kit.screenScale()
	local tap = math.ceil(MIN_TAP / scale)
	local buttonH = math.max(s.button, tap)
	local shortTop, shortBottom = ShortLook.face(GREY_TOP, GREY_BOTTOM) -- (shortRed) can't afford yet

	local card = frame(row.id, parent)
	card.LayoutOrder = order
	card.Size = UDim2.new(1, 0, 0, math.max(s.rowH, buttonH + 12))
	card.BackgroundTransparency = if row.hired then 0 else 0.35
	card.BackgroundColor3 = Kit.WHITE
	Kit.corner(card, UDim.new(0, 18))
	local edge = Kit.stroke(card, 3)
	edge.Color = Kit.line()
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	pad.Parent = card

	local who = frame("Who", card)
	who.AnchorPoint = Vector2.new(0, 0.5)
	who.Position = UDim2.fromScale(0, 0.5)
	who.Size = UDim2.fromOffset(s.who, s.who)
	who.BackgroundTransparency = 0
	who.BackgroundColor3 = WHO_FILL
	Kit.corner(who, UDim.new(0.5, 0))
	Kit.stroke(who, 3)
	local whoIcon = frame("Icon", who)
	whoIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	whoIcon.Position = UDim2.fromScale(0.5, 0.5)
	whoIcon.Size = UDim2.fromScale(0.7, 0.7)
	-- each helper's own picture (issue 1036), faded until hired; Icons.draw falls back if an id has none
	-- (helperLooks, issue 2329) a hired helper's picture follows the look and smock the server sent back
	local own = `Staff{row.id}`
	local shown = if row.hired
		then HelperFace.shown(row.id)
		else { look = row.id, smock = HelperLookRules.DEFAULT_SMOCK }
	if Icons.IMAGES[HelperLookRules.picture(shown.look)] or Icons.IMAGES[own] then
		whoIcon.Size = UDim2.fromScale(0.92, 0.92)
		local face, disc = HelperFace.draw(shown.look, shown.smock, whoIcon, not row.hired)
		if disc then
			who.BackgroundColor3 = disc
		end
		if face == "model" then
			whoIcon.Size = UDim2.fromScale(1, 1)
		elseif LiveFlags.isOn(HelperViewRules.STATS_FLAG) then
			-- (helperStats, issue 1248) the square picture's corners poked past the ring: round the picture itself,
			-- a little inside the ring's stroke
			whoIcon.Size = UDim2.fromScale(0.86, 0.86)
			for _, piece in whoIcon:GetDescendants() do
				if piece:IsA("ImageLabel") and piece:FindFirstChildOfClass("UICorner") == nil then
					Kit.corner(piece, UDim.new(0.5, 0))
				end
			end
		end
	else
		Icons.draw(if row.hired then "Helper" elseif row.pass then "Star" else "Coins", whoIcon)
	end
	local id = row.id
	if row.hired and canRename then
		-- the round picture is the Rename button, with a pencil on it, as in the Pets window (issue 487)
		local rename = Instance.new("TextButton")
		rename.Name = "Rename"
		rename.BackgroundTransparency = 1
		rename.Text = ""
		rename.Size = UDim2.fromScale(1, 1)
		rename.ZIndex = 4
		rename:SetAttribute("Says", `Rename {row.name}`)
		rename.Parent = who
		rename.Activated:Connect(function()
			tell(renameListeners, id)
		end)
		local pencil = frame("Pencil", who)
		pencil.AnchorPoint = Vector2.new(0.5, 0.5)
		pencil.Position = UDim2.fromScale(0.86, 0.86)
		pencil.Size = UDim2.fromOffset(s.pencil, s.pencil)
		pencil.BackgroundTransparency = 0
		pencil.BackgroundColor3 = Kit.WHITE
		pencil.ZIndex = 3
		Kit.corner(pencil, UDim.new(0.5, 0))
		Kit.stroke(pencil, 2)
		Icons.draw("Pencil", pencil)
	end
	if row.hired and LiveFlags.isOn(HelperLookRules.FLAG) then
		-- (helperLooks, issue 1747) a brush on the picture's bottom left, across from the pencil, opens the look card
		local outfit = Instance.new("ImageButton")
		outfit.Name = "Look"
		outfit.AnchorPoint = Vector2.new(0.5, 0.5)
		outfit.Position = UDim2.fromScale(0.14, 0.86)
		outfit.Size = UDim2.fromOffset(math.max(s.pencil, tap), math.max(s.pencil, tap))
		outfit.BackgroundTransparency = 1
		outfit.Image = ""
		outfit.ZIndex = 5
		outfit:SetAttribute("Says", `Change how {row.name} looks`)
		outfit.Parent = who
		local face = frame("Face", outfit)
		face.AnchorPoint = Vector2.new(0.5, 0.5)
		face.Position = UDim2.fromScale(0.5, 0.5)
		face.Size = UDim2.fromOffset(s.pencil, s.pencil)
		face.BackgroundTransparency = 0
		face.BackgroundColor3 = Kit.WHITE
		face.ZIndex = 5
		Kit.corner(face, UDim.new(0.5, 0))
		Kit.stroke(face, 2)
		Icons.draw("Brush", face)
		outfit.Activated:Connect(function()
			tell(lookListeners, id)
		end)
	end

	-- the buttons, right to left: Level up, Takes (or Lou's pass)
	local right = frame("Buttons", card)
	right.AnchorPoint = Vector2.new(1, 0.5)
	right.Position = UDim2.fromScale(1, 0.5)
	right.AutomaticSize = Enum.AutomaticSize.X
	right.Size = UDim2.fromOffset(0, buttonH)
	local rightList = Instance.new("UIListLayout")
	rightList.FillDirection = Enum.FillDirection.Horizontal
	rightList.HorizontalAlignment = Enum.HorizontalAlignment.Right
	rightList.VerticalAlignment = Enum.VerticalAlignment.Center
	rightList.SortOrder = Enum.SortOrder.LayoutOrder
	rightList.Padding = UDim.new(0, BUTTON_GAP)
	rightList.Parent = right
	local used = 0
	local petShown, petTwo = petsOn(row)
	local twoLines = row.hired and (allTwo or needsTwoLines(row, s, rowW, buttonH))
	if petShown then
		petBox(row, 1, HelperViewRules.petOf(id, pets), buttonH, right)
		used += buttonH + BUTTON_GAP
		if petTwo then
			petBox(row, 2, petTwo, buttonH, right)
			used += buttonH + BUTTON_GAP
		end
	end
	if row.hired then
		local modeText = HelperViewRules.modeText(row)
		local mode = Window.button(
			"Mode",
			if twoLines then (string.gsub(modeText, ": ", ":\n", 1)) else modeText,
			right,
			SOFT_TOP,
			SOFT_BOTTOM
		)
		mode.LayoutOrder = 1
		mode.TextColor3 = Kit.INK
		mode.TextStrokeTransparency = 1
		mode.TextSize = s.buttonText
		mode.TextWrapped = true -- if the font still runs wide, two lines rather than a cut word (issue 698)
		local modeW = if twoLines then narrowModeWidth(s) else modeWidth(s)
		mode.Size = UDim2.fromOffset(modeW, buttonH)
		mode:SetAttribute("Says", DeviceWords.say(`{row.name} takes {row.modeName}. Tap to change`))
		mode.Activated:Connect(function()
			tell(modeListeners, id)
		end)
		used += modeW + BUTTON_GAP
		local levelText = HelperViewRules.levelText(row)
		if levelText then
			local level = Window.button(
				"Level",
				if twoLines then (string.gsub(levelText, " · ", "\n", 1)) else levelText,
				right,
				if row.short then shortTop else GREEN_TOP,
				if row.short then shortBottom else GREEN_BOTTOM
			)
			level.LayoutOrder = 2
			level.TextSize = s.buttonText
			level.TextWrapped = twoLines
			local levelW = if twoLines then narrowLevelWidth(s) else levelWidth(s)
			level.Size = UDim2.fromOffset(levelW, buttonH)
			level:SetAttribute("Says", `Level up {row.name} for {row.nextCost} coins`)
			level.Activated:Connect(function()
				if not BuyGuard.take(`helper:{id}`) then
					return -- buyGuard: a second tap too soon (issue 1234)
				end
				tell(levelListeners, id)
			end)
			used += levelW + BUTTON_GAP
		end
	elseif HelperViewRules.hireText(row) ~= nil then
		-- menuOnly (issue 1033, Derek: "it should just be hire new worker through menu"): hire right here
		local hireText = HelperViewRules.hireText(row) :: string
		local hire = Window.button(
			"Hire",
			hireText,
			right,
			if row.short then shortTop else GREEN_TOP,
			if row.short then shortBottom else GREEN_BOTTOM
		)
		hire.LayoutOrder = 1
		hire.TextSize = s.buttonText
		local hireW =
			math.max(math.ceil(measure(hireText, s.buttonText)) + BUTTON_PAD, levelWidth(s))
		hire.Size = UDim2.fromOffset(hireW, buttonH)
		hire:SetAttribute("Says", `Hire {row.name} for {row.price or 0} coins`)
		hire.Activated:Connect(function()
			if not BuyGuard.take(`helper:{id}`) then
				return -- buyGuard: Level up takes Hire's place, so the same spot waits (issue 1234)
			end
			tell(hireListeners, id)
		end)
		used += hireW + BUTTON_GAP
	elseif row.pass and canShop then
		local text = "See the pass"
		local pass = Window.button("Pass", text, right, GOLD_TOP, GOLD_BOTTOM)
		pass.LayoutOrder = 1
		pass.TextColor3 = Kit.INK
		pass.TextStrokeTransparency = 1
		pass.TextSize = s.buttonText
		local passW = math.ceil(measure(text, s.buttonText)) + BUTTON_PAD
		pass.Size = UDim2.fromOffset(passW, buttonH)
		pass:SetAttribute("Says", "See the Extra Worker pass in the Shop")
		pass.Activated:Connect(function()
			for _, listener in passListeners do
				task.spawn(listener)
			end
		end)
		used += passW + BUTTON_GAP
	end

	local text = frame("Text", card)
	text.Position = UDim2.fromOffset(s.who + 12, 0)
	text.Size = UDim2.new(1, -(s.who + 12 + used + 4), 1, 0)
	local textList = Instance.new("UIListLayout")
	textList.SortOrder = Enum.SortOrder.LayoutOrder
	textList.VerticalAlignment = Enum.VerticalAlignment.Center
	textList.Parent = text
	local name = words("Name", text, s.name)
	name.LayoutOrder = 1
	name.Size = UDim2.new(1, 0, 0, s.name + 6)
	Kit.shrinkToFit(name, s.name)
	name.Text = row.name
	local say = words("Says", text, s.say)
	say.LayoutOrder = 2
	say.FontFace = Kit.BODY_FACE
	say.TextColor3 = Kit.INK_SOFT
	say.Size = UDim2.new(1, 0, 0, s.say + 6)
	Kit.shrinkToFit(say, s.say)
	say.Text = HelperViewRules.say(row)
	if LiveFlags.isOn(HelperViewRules.STATS_FLAG) then
		-- (helperStats, issue 1248) what their level gives, and in green what the next one adds
		-- the fullest words that fit beside the buttons (a phone with bigger text takes the shorter ones)
		local textW = rowW - 20 - (s.who + 12 + used + 4)
		local fit = 1
		while fit < 3 do
			local stat = HelperViewRules.statText(row, fit) or ""
			local gain = HelperViewRules.nextText(row, fit) or ""
			if math.max(measure(stat, s.say), measure(gain, s.say)) <= textW then
				break
			end
			fit += 1
		end
		say.Text = HelperViewRules.statText(row, fit) or say.Text
		local nextWords = HelperViewRules.nextText(row, fit)
		if nextWords then
			local gain = words("Next", text, s.say)
			gain.LayoutOrder = 3
			gain.FontFace = Kit.BODY_FACE
			gain.TextColor3 = Kit.gain() -- (helperStats) the next level's gain, a green that reads on white
			gain.Size = UDim2.new(1, 0, 0, s.say + 6)
			Kit.shrinkToFit(gain, s.say)
			gain.Text = nextWords
		end
	end
end

local redraw: () -> ()

-- (helperTabs) The two tabs into `row`, each `height` design px tall, as the Build window's tabs: a round picture and
-- the word, the chosen one filled, the dot on Your tub when its next step can be bought now.
local function drawTabs(row: Frame, height: number, view: HelperTabRules.View): number
	for _, child in row:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local picSize = height - 12
	local used = 0
	for index, name in HelperTabRules.ORDER do
		local on = name == chosenTab
		local dot = name == HelperTabRules.TUB and view.dot
		local button = Instance.new("TextButton")
		button.Name = `Tab{index}`
		button.LayoutOrder = index
		button.AutoButtonColor = true
		button.AutomaticSize = Enum.AutomaticSize.X
		button.Size = UDim2.fromOffset(0, height)
		button.Font = Kit.FONT
		button.TextSize = TAB_TEXT
		button.Text = name
		button.BackgroundColor3 = if on then TAB_ON else Kit.WHITE
		button.TextColor3 = if on then Kit.WHITE else Kit.INK
		button:SetAttribute("Says", if dot then `{name}, something to buy` else name)
		Kit.minText(button)
		Kit.corner(button, UDim.new(0.5, 0))
		local edge = Kit.stroke(button, 3)
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Color = Kit.INK
		local side = Instance.new("UIPadding")
		side.PaddingLeft, side.PaddingRight =
			UDim.new(0, picSize + 14), UDim.new(0, if dot then 32 else 22)
		side.Parent = button
		local pic = frame("Picture", button)
		pic.AnchorPoint = Vector2.new(0, 0.5)
		pic.Position = UDim2.new(0, -(picSize + 8), 0.5, 0)
		pic.Size = UDim2.fromOffset(picSize, picSize)
		pic.BackgroundTransparency = 0
		pic.BackgroundColor3 = Kit.WHITE
		Kit.corner(pic, UDim.new(0.5, 0))
		local art = frame("Art", pic)
		art.AnchorPoint = Vector2.new(0.5, 0.5)
		art.Position = UDim2.fromScale(0.5, 0.5)
		art.Size = UDim2.fromScale(0.86, 0.86)
		Icons.draw(
			if name == HelperTabRules.TUB then view.tabIcon else HelperTabRules.HELPERS_ICON,
			art
		)
		if dot then
			local mark = frame("Dot", button)
			mark.AnchorPoint = Vector2.new(0.5, 0.5)
			mark.Position = UDim2.new(1, 10, 0.5, 0)
			mark.Size = UDim2.fromOffset(14, 14)
			mark.BackgroundTransparency = 0
			mark.BackgroundColor3 = DOT
			Kit.corner(mark, UDim.new(0.5, 0))
		end
		button.Activated:Connect(function()
			if chosenTab ~= name then
				chosenTab = name
				focusTub = name == HelperTabRules.TUB
				redraw()
			end
		end)
		button.Parent = row
		used += math.ceil(measure(name, TAB_TEXT)) + picSize + 14 + (if dot then 32 else 22) + TAB_GAP
	end
	return used
end

local function tubPressed(id: string)
	-- the same spot as the Build window's Build buttons: a double tap across the two never buys twice
	if not BuyGuard.take("build:build") then
		return
	end
	tell(tubListeners, id)
end

function redraw()
	local p = parts
	if p == nil then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	local width = math.min(Window.wide(s.width, p.window), screenWidth(scale) - SCREEN_MARGIN)
	local view = tubView
	-- (tubInBuild, issue 2349) with Your tub in the Build window, no tabs here
	local tabbed = view ~= nil and HelperTabRules.inHelpers(LiveFlags.isOn)
	chosenTab = HelperTabRules.pick(chosenTab, tabbed)
	local band = if tabbed and short then s.band + BAND_GROW else s.band
	Window.fit(p.window, width, band, s.title, s.badge, if short then SHORT_SHIFT else nil)
	local pad = UDim.new(0, s.pad)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		pad, pad, UDim.new(0, s.pad - 4), pad
	p.stack.Padding = UDim.new(0, s.gap)
	p.tabsRow.Visible = tabbed and not short
	p.bandTabs.Visible = tabbed and short
	local onTub = tabbed and chosenTab == HelperTabRules.TUB
	p.rowsFrame.Visible = not onTub
	p.tubFrame.Visible = onTub
	if view and tabbed then
		local tap = math.ceil(MIN_TAP / scale)
		if short then
			-- inside the band, right of the title
			local height = math.max(band - BAND_GROW, tap)
			local title = p.window.title
			local x = title.Position.X.Offset + measure(title.Text, s.title) + 16
			p.bandTabs.Position = UDim2.new(0, x, 0.5, 0)
			p.bandTabs.Size = UDim2.fromOffset(0, height)
			drawTabs(p.bandTabs, height, view)
		else
			local height = math.max(TAB_HIGH, tap)
			p.tabsRow.Size = UDim2.new(1, 0, 0, height + 8)
			drawTabs(p.tabsRow, height, view)
		end
	end
	for _, child in p.rowsFrame:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	if onTub and view then
		local green = HelperTubTab.draw(view, p.tubFrame, short, width - 2 * s.pad - 8, tubPressed)
		-- (helperTabs) a controller's focus lands on the green button as the tab opens; the content swaps at once,
		-- with no slide, so Reduced Motion needs nothing more
		if focusTub and green and Comfort.input() == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = green
		end
		focusTub = false
		return
	end
	local rowW = width - 2 * s.pad - 20
	-- (helperPetTwo) once a row with two pet boxes needs its buttons on two lines, every row does the same
	local buttonH = math.max(s.button, math.ceil(MIN_TAP / scale))
	local allTwo = false
	for _, row in rows do
		local _, two = petsOn(row)
		allTwo = allTwo or (two ~= nil and needsTwoLines(row, s, rowW, buttonH))
	end
	for index, row in rows do
		drawRow(row, index, s, p.rowsFrame, rowW, allTwo)
	end
end

function HelpersWindow.set(newRows: { HelperViewRules.Row }, rename: boolean, shop: boolean)
	rows, canRename, canShop = newRows, rename, shop
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
end

function HelpersWindow.onMode(fn: (id: string) -> ())
	table.insert(modeListeners, fn)
end

function HelpersWindow.onHire(fn: (id: string) -> ())
	table.insert(hireListeners, fn)
end

function HelpersWindow.onLevel(fn: (id: string) -> ())
	table.insert(levelListeners, fn)
end

function HelpersWindow.onRename(fn: (id: string) -> ())
	table.insert(renameListeners, fn)
end

function HelpersWindow.onLook(fn: (id: string) -> ())
	table.insert(lookListeners, fn)
end

function HelpersWindow.onPass(fn: () -> ())
	table.insert(passListeners, fn)
end

function HelpersWindow.setPets(newPets: { CrateRules.Pet }, second: boolean?)
	pets, secondSlot = newPets, second == true
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
end

function HelpersWindow.onPet(fn: (id: string, index: number) -> ())
	table.insert(petListeners, fn)
end

-- (helperTabs) The Your tub tab: HelperTabRules.view, or nil while the Build state has not come (no strip then).
function HelpersWindow.setTub(view: HelperTabRules.View?)
	tubView = view
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
end

function HelpersWindow.onTub(fn: (id: string) -> ())
	table.insert(tubListeners, fn)
end

-- (helperTabs) Shows tab `name` (Helpers or Your tub); the UI gate's scenes use it after the window opens.
function HelpersWindow.choose(name: string)
	chosenTab = name
	redraw()
end

function HelpersWindow.build(root: Instance): Frame
	local window = Window.new(HelperViewRules.WINDOW, "Helpers", "Helpers", root)
	window.close.Activated:Connect(function()
		window.layer.Visible = false
	end)
	-- (issue 2329) a look or smock the server sent back redraws the open window's pictures
	HelperFace.onChange(function()
		if window.layer.Visible then
			redraw()
		end
	end)
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.layer.Visible then
			chosenTab = HelperTabRules.opening() -- (helperTabs) every open starts on Helpers
			redraw()
		end
	end)

	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	-- (helperTabs) the strip's row, the helpers' rows and the Your tub tab, top down; with the switch off only the
	-- rows show, where they always were
	local bodyList = Instance.new("UIListLayout")
	bodyList.SortOrder = Enum.SortOrder.LayoutOrder
	bodyList.Parent = window.body
	local tabsRow = frame("Tabs", window.body)
	tabsRow.LayoutOrder = 0
	tabsRow.Visible = false
	local tabsList = Instance.new("UIListLayout")
	tabsList.FillDirection = Enum.FillDirection.Horizontal
	tabsList.VerticalAlignment = Enum.VerticalAlignment.Top
	tabsList.SortOrder = Enum.SortOrder.LayoutOrder
	tabsList.Padding = UDim.new(0, TAB_GAP)
	tabsList.Parent = tabsRow
	local bandTabs = frame("Tabs", window.band)
	bandTabs.AnchorPoint = Vector2.new(0, 0.5)
	bandTabs.AutomaticSize = Enum.AutomaticSize.X
	bandTabs.Visible = false
	local bandList = tabsList:Clone() :: UIListLayout
	bandList.VerticalAlignment = Enum.VerticalAlignment.Center
	bandList.Parent = bandTabs
	local tubFrame = frame("Tub", window.body)
	tubFrame.LayoutOrder = 2
	tubFrame.AutomaticSize = Enum.AutomaticSize.Y
	tubFrame.Size = UDim2.fromScale(1, 0)
	tubFrame.Visible = false
	local rowsFrame = frame("Rows", window.body)
	rowsFrame.LayoutOrder = 1
	rowsFrame.AutomaticSize = Enum.AutomaticSize.Y
	rowsFrame.Size = UDim2.fromScale(1, 0)
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.Padding = UDim.new(0, 10)
	stack.Parent = rowsFrame

	parts = {
		window = window,
		pad = pad,
		stack = stack,
		rowsFrame = rowsFrame,
		tabsRow = tabsRow,
		bandTabs = bandTabs,
		tubFrame = tubFrame,
	}
	for _, flag in { HelperTabRules.FLAG, HelperTabRules.BUILD_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				if window.layer.Visible then
					redraw()
				end
			end)
	end
	for _, flag in { HelperViewRules.FLAG, WorkerRules.FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				if
					not (LiveFlags.isOn(HelperViewRules.FLAG) and LiveFlags.isOn(WorkerRules.FLAG))
				then
					window.layer.Visible = false
				end
			end)
	end
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	redraw()
	return window.layer
end

return HelpersWindow
