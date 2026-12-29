--!strict
-- BedCatRow (switch bedCat, issue 5185): the lines at the foot of the Index's cat popout that say what the cat gives on
-- the spa's bed, with the button that puts it there in Suds's place. On the cat that is there now the button brings
-- Suds back. A cat not washed yet shows its bonus alone. Nothing shows before the Main Quests are done
-- (BedCatRules.open), and nothing here ever opens by itself.
--
--   BedCatRow.build(parent, order)     makes the row once, hidden
--   BedCatRow.set(cat, washed, width)  the row for `cat`, `width` design px wide; nil for a pet or a look hides it
--   BedCatRow.onPut(fn)                fn(cat) when the button is tapped: a cat's name, or Suds's
--
-- The button changes the moment it is tapped; the server's answer is the Player attribute BedCat, and without one in
-- ANSWER seconds the row shows what the server last said.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BedCatRules = require(Shared:WaitForChild("BedCatRules"))
local CatRules = require(Shared:WaitForChild("CatRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local BonusPic = require(script.Parent:WaitForChild("BonusPic"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local Window = require(script.Parent:WaitForChild("Window"))

local BedCatRow = {}

local ANSWER = 3 -- seconds
local TAP = 46 -- real px: the button stays at least 44 px tall on a phone
local TEXT = 21
local BUTTON_TEXT = 24
local PUT_TOP, PUT_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local BACK_TOP, BACK_BOTTOM = Color3.fromHex("6CC8F5"), Color3.fromHex("2F8FD0")

type Row = { box: Frame, bonus: TextLabel, put: TextButton, back: TextButton }

local row: Row? = nil
local shown: string? = nil -- the popout's cat
local canPut = false -- it was washed
local tapped: string? = nil -- the pick on its way to the server
local taps = 0
local put: ((cat: string) -> ())? = nil

local function onBed(): string
	return tapped
		or BedCatRules.clean(Players.LocalPlayer:GetAttribute(BedCatRules.ATTRIBUTE))
		or BedCatRules.DEFAULT
end

-- The picture in a button: the cat that goes on the bed at its tap.
local function face(button: TextButton, cat: string, high: number)
	local side = high - 12
	local holder = button:FindFirstChild("Cat") :: Frame?
	if holder == nil then
		local made = Instance.new("Frame")
		made.Name = "Cat"
		made.BackgroundTransparency = 1
		made.AnchorPoint = Vector2.new(0, 0.5)
		made.Position = UDim2.new(0, 8, 0.5, 0)
		made.ZIndex = button.ZIndex + 1
		made.Parent = button
		holder = made
	end
	local h = holder :: Frame
	h.Size = UDim2.fromOffset(side, side)
	if h:GetAttribute("Cat") ~= cat then
		h:SetAttribute("Cat", cat)
		Portraits.draw(cat, CatRules.rarityOf(cat) or "Common", h, true)
	end
end

local function draw()
	local r = row
	if r == nil then
		return
	end
	local cat = shown
	local open = cat ~= nil
		and BedCatRules.open(
			Players.LocalPlayer:GetAttribute(GuideRules.AT_ATTRIBUTE),
			LiveFlags.isOn
		)
	r.box.Visible = open
	if cat == nil or not open then
		return
	end
	local here = onBed() == cat
	local line = BedCatRules.line(cat)
	line = if here then `On your bed: {line}` else `{line} on your bed`
	r.bonus.Text = line
	BonusPic.decorate(r.bonus, line, TEXT)
	local high = math.max(48, math.ceil(TAP / Kit.screenScale()))
	r.put.Visible = canPut and not here
	r.back.Visible = here
	local button = if here then r.back else r.put
	button.Size = UDim2.new(1, 0, 0, high)
	if button.Visible then
		face(button, if here then BedCatRules.DEFAULT else cat, high)
	end
end

local function tap(cat: string)
	taps += 1
	local mine = taps
	tapped = cat
	draw()
	if put then
		put(cat)
	end
	task.delay(ANSWER, function()
		if taps == mine and tapped ~= nil then
			tapped = nil
			draw()
		end
	end)
end

function BedCatRow.set(cat: string?, washed: boolean, width: number)
	shown = cat
	canPut = washed
	if row then
		row.box.Size = UDim2.fromOffset(width, 0)
	end
	draw()
end

function BedCatRow.onPut(fn: (cat: string) -> ())
	put = fn
end

function BedCatRow.build(parent: Instance, order: number)
	local box = Instance.new("Frame")
	box.Name = "BedCat"
	box.BackgroundTransparency = 1
	box.LayoutOrder = order
	box.AutomaticSize = Enum.AutomaticSize.Y
	box.Visible = false
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 6)
	list.Parent = box
	local bonus = Instance.new("TextLabel")
	bonus.Name = "Bonus"
	bonus.BackgroundTransparency = 1
	bonus.Font = Kit.FONT
	bonus.TextColor3 = Kit.INK
	bonus.TextSize = TEXT
	bonus.TextXAlignment = Enum.TextXAlignment.Left
	bonus.Size = UDim2.new(1, 0, 0, TEXT + 6)
	bonus.LayoutOrder = 1
	Kit.minText(bonus)
	bonus.Parent = box
	local function button(name: string, text: string, top: Color3, bottom: Color3): TextButton
		local b = Window.button(name, text, box, top, bottom)
		b.LayoutOrder = 2
		b.TextSize = BUTTON_TEXT
		b.Visible = false
		return b
	end
	local putButton = button("PutOnBed", "Put on bed", PUT_TOP, PUT_BOTTOM)
	local backButton = button("SudsBack", "Bring Suds back", BACK_TOP, BACK_BOTTOM)
	putButton.Activated:Connect(function()
		if shown then
			tap(shown)
		end
	end)
	backButton.Activated:Connect(function()
		tap(BedCatRules.DEFAULT)
	end)
	box.Parent = parent
	row = { box = box, bonus = bonus, put = putButton, back = backButton }
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal(BedCatRules.ATTRIBUTE):Connect(function()
		tapped = nil
		draw()
	end)
end

return BedCatRow
