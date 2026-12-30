--!strict
-- Dropdown: the shared pick-one menu (issue 2716, switch settingsDropdowns; Derek 2026-12-09: "dropdown menus with
-- options in text are better for these"). Use it for every choice of one option from a few, in place of a row of
-- little picture boxes: one button shows the picked option's small picture and its name with a down arrow, and a tap
-- opens the options as a list, each a small picture and its name, the picked one green. A tap on an option picks it
-- and closes the list; a second tap on the button, a tap anywhere else on the window, or the window closing closes it
-- too. The list draws over the window (`overlay`, usually the window's card) so the rows under it never cover it, opens
-- below the button or above when there is no room (DropdownRules.place), and scrolls past DropdownRules.MAX_ROWS.
-- Every row is 44 real px tall at the smallest scale. UI never decides an outcome: onPick(id) reports the pick and the
-- caller applies it and calls setPicked.
--
--   local d = Dropdown.new(name, parent, overlay, onPick)   the button goes in `parent`, the list in `overlay`
--   d.button                     the button (position it like any GuiObject)
--   d.setOptions({ {id, text, icon?, iconScale?} })         icon is an Icons name; iconScale (0..1) of the picture box
--   d.setPicked(id)              the option the button shows and the list marks green
--   d.setSize(width, height, textSize)   design px
--   d.open(), d.close(), d.isOpen()
--   d.place()                    places the open list again (call after the button moved)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DropdownRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DropdownRules"))

local DeviceWords = require(script.Parent:WaitForChild("DeviceWords"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local PadPop = require(script.Parent:WaitForChild("PadPop"))
local ScrollPlace = require(script.Parent:WaitForChild("ScrollPlace"))

local Dropdown = {}

export type Option = DropdownRules.Option
export type Dropdown = {
	button: TextButton,
	setOptions: (options: { Option }) -> (),
	setPicked: (id: string?) -> (),
	setSize: (width: number, height: number, textSize: number) -> (),
	open: () -> (),
	close: () -> (),
	isOpen: () -> boolean,
	place: () -> (),
}

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local FIELD_TOP, FIELD_BOTTOM = Color3.fromHex("FFFFFF"), Color3.fromHex("F3E9DF")
local LIST_Z = 30 -- over the window's own rows and the old song list (20)
local ARROW = 22 -- design px: the down arrow's box

local function gradient(parent: Instance, top: Color3, bottom: Color3): UIGradient
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(top, bottom)
	g.Parent = parent
	return g
end

local function frame(name: string, parent: Instance, z: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.ZIndex = z
	f.Parent = parent
	return f
end

-- A picture box with the option's icon, scaled inside it by iconScale.
local function picture(parent: GuiObject, option: Option?, z: number)
	local box = parent:FindFirstChild("Picture") :: Frame?
	if box == nil then
		box = frame("Picture", parent, z)
	end
	local b = box :: Frame
	for _, child in b:GetChildren() do
		child:Destroy()
	end
	if option == nil or option.icon == nil then
		b.Visible = false
		return
	end
	b.Visible = true
	local inner = frame("Inner", b, z)
	local scale = math.clamp(option.iconScale or 1, 0.3, 1)
	inner.AnchorPoint = Vector2.new(0.5, 0.5)
	inner.Position = UDim2.fromScale(0.5, 0.5)
	inner.Size = UDim2.fromScale(scale, scale)
	local drawn = Icons.draw(option.icon :: string, inner)
	drawn.ZIndex = z
end

local function label(name: string, parent: Instance, z: number): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.Font = Kit.FONT
	text.TextColor3 = Kit.INK
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.TextTruncate = Enum.TextTruncate.AtEnd
	text.ZIndex = z
	Kit.minText(text)
	text.Parent = parent
	return text
end

-- The down arrow: two short ink bars in a V (no font glyph, so it never shows as a box on a device without it).
local function arrow(parent: Instance, z: number): Frame
	local box = frame("Arrow", parent, z)
	box.AnchorPoint = Vector2.new(1, 0.5)
	box.Size = UDim2.fromOffset(ARROW, ARROW)
	for index, angle in { 45, -45 } do
		local bar = frame(`Bar{index}`, box, z)
		bar.BackgroundTransparency = 0
		bar.BackgroundColor3 = Kit.INK
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Size = UDim2.fromOffset(14, 5)
		bar.Position = UDim2.new(0.5, if index == 1 then -4 else 4, 0.5, 2)
		bar.Rotation = angle
		Kit.corner(bar, UDim.new(0.5, 0))
	end
	return box
end

function Dropdown.new(
	name: string,
	parent: Instance,
	overlay: GuiObject,
	onPick: (id: string) -> ()
): Dropdown
	local options: { Option } = {}
	local pickedId: string? = nil
	local shownRows = DropdownRules.MAX_ROWS -- whole options the open list shows (set by place)
	local width, height, textSize = 200, DropdownRules.ROW, 22

	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = ""
	button.AutoButtonColor = true
	button.BackgroundColor3 = Kit.WHITE
	button.Parent = parent
	Kit.corner(button, UDim.new(0, 14))
	Kit.stroke(button, 3)
	gradient(button, FIELD_TOP, FIELD_BOTTOM)
	local say = label("Say", button, 1)
	say.TextWrapped = true
	local down = arrow(button, 1)

	-- the sink: a blank button over the whole window under the list, so a tap anywhere else closes the list and never
	-- reaches a button under it (an Active frame does not block buttons)
	local sink = Instance.new("TextButton")
	sink.Name = `{name}Sink`
	sink.Text = ""
	sink.AutoButtonColor = false
	sink.BackgroundTransparency = 1
	sink.Selectable = false
	sink.Size = UDim2.fromScale(1, 1)
	sink.ZIndex = LIST_Z - 1
	sink.Visible = false
	sink.Parent = overlay

	local list = Instance.new("ScrollingFrame")
	list.Name = `{name}List`
	list.Visible = false
	list.ZIndex = LIST_Z
	list.BackgroundColor3 = Kit.CREAM
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 8
	list.ScrollBarImageColor3 = Kit.INK
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Parent = overlay
	Kit.corner(list, UDim.new(0, 16))
	Kit.stroke(list, 4).Color = Kit.INK
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight =
		UDim.new(0, DropdownRules.PAD), UDim.new(0, DropdownRules.PAD + 4)
	pad.PaddingTop, pad.PaddingBottom =
		UDim.new(0, DropdownRules.PAD), UDim.new(0, DropdownRules.PAD)
	pad.Parent = list
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, DropdownRules.GAP)
	layout.Parent = list

	local items: { [string]: { slot: Frame, button: TextButton, gradient: UIGradient } } = {}
	local order: { string } = {} -- option ids, top to bottom
	local d: Dropdown

	local function drawButton()
		local option = DropdownRules.picked(options, pickedId)
		local side = height - 16
		picture(button, option, 1)
		local box = button:FindFirstChild("Picture") :: Frame?
		local left = 12
		if box and box.Visible then
			box.AnchorPoint = Vector2.new(0, 0.5)
			box.Position = UDim2.new(0, 10, 0.5, 0)
			box.Size = UDim2.fromOffset(side, side)
			left = 10 + side + 8
		end
		say.Text = if option then option.text else ""
		say.TextSize = textSize
		say.AnchorPoint = Vector2.new(0, 0.5)
		say.Position = UDim2.new(0, left, 0.5, 0)
		-- a long name takes two lines before it is cut short
		say.Size = UDim2.new(1, -left - ARROW - 14, 1, -8)
		down.Position = UDim2.new(1, -10, 0.5, 0)
		local wording = if option then option.text else name
		button:SetAttribute("Says", DeviceWords.say(`{wording}: tap to choose`)) -- (deviceWords)
	end

	local function drawItems()
		for id, item in items do
			item.gradient.Color = if id == pickedId
				then ColorSequence.new(GREEN_TOP, GREEN_BOTTOM)
				else ColorSequence.new(FIELD_TOP, FIELD_BOTTOM)
			local edge = item.button:FindFirstChildOfClass("UIStroke") :: UIStroke?
			if edge then
				edge.Thickness = if id == pickedId then 4 else 3
			end
		end
	end

	local function buildItems()
		for _, item in items do
			item.slot:Destroy()
		end
		table.clear(items)
		table.clear(order)
		local row = DropdownRules.ROW
		for index, option in options do
			-- each option sits in a see-through slot that keeps its place in the list while the option hides out of view
			local slot = frame(option.id, list, LIST_Z + 1)
			slot.LayoutOrder = index
			slot.Size = UDim2.new(1, 0, 0, row)
			local item = Instance.new("TextButton")
			item.Name = "Option"
			item.Text = ""
			item.AutoButtonColor = true
			item.BackgroundColor3 = Kit.WHITE
			item.Size = UDim2.fromScale(1, 1)
			item.ZIndex = LIST_Z + 1
			item:SetAttribute("Says", option.text)
			Kit.corner(item, UDim.new(0, 12))
			Kit.stroke(item, 3)
			local g = gradient(item, FIELD_TOP, FIELD_BOTTOM)
			picture(item, option, LIST_Z + 2)
			local box = item:FindFirstChild("Picture") :: Frame?
			local left = 12
			if box and box.Visible then
				box.AnchorPoint = Vector2.new(0, 0.5)
				box.Position = UDim2.new(0, 8, 0.5, 0)
				box.Size = UDim2.fromOffset(row - 16, row - 16)
				left = 8 + row - 16 + 8
			end
			local text = label("Say", item, LIST_Z + 2)
			text.Text = option.text
			text.AnchorPoint = Vector2.new(0, 0.5)
			text.Position = UDim2.new(0, left, 0.5, 0)
			text.Size = UDim2.new(1, -left - 8, 1, -8)
			text.TextWrapped = true -- a long name takes two lines before it is cut short
			text.TextSize = textSize
			local id = option.id
			item.Activated:Connect(function()
				d.close()
				onPick(id)
			end)
			item.Parent = slot
			items[id] = { slot = slot, button = item, gradient = g }
			table.insert(order, id)
		end
		local shown = #options * row + math.max(0, #options - 1) * DropdownRules.GAP
		list.CanvasSize = UDim2.fromOffset(0, shown + 2 * DropdownRules.PAD)
		drawItems()
	end

	-- An option scrolled wholly out of the list's view hides, so nothing out of sight can take a tap or lie over the
	-- window (the scroll clips it on a device; hiding also keeps the UI gate's picture checks true).
	-- A controller's selection only goes to an option that shows, and brings it into view: with the list held by one
	-- (padPops) every option shows.
	local function showInView()
		local held = PadPop.isOpen(list)
		-- CanvasPosition is screen px, the options' places design px (issue 5343)
		local from = list.CanvasPosition.Y / ScrollPlace.scaleOf(list)
		local to = from + list.Size.Y.Offset
		local step = DropdownRules.ROW + DropdownRules.GAP
		for index, id in order do
			local top = DropdownRules.PAD + (index - 1) * step
			items[id].button.Visible = held or top < to and top + DropdownRules.ROW > from
		end
	end

	local function place()
		if not list.Visible then
			return
		end
		-- the button's spot in the overlay's design px: on-screen pixels over the screen scale
		local scale = if height > 0 then button.AbsoluteSize.Y / height else 1
		if scale <= 0 then
			scale = 1
		end
		local right = (
			button.AbsolutePosition.X
			+ button.AbsoluteSize.X
			- overlay.AbsolutePosition.X
		) / scale
		local top = (button.AbsolutePosition.Y - overlay.AbsolutePosition.Y) / scale
		local roomX, room = overlay.AbsoluteSize.X / scale, overlay.AbsoluteSize.Y / scale
		-- a window that runs past the screen's bottom keeps the list and its sink on the screen
		local screen = overlay:FindFirstAncestorWhichIsA("LayerCollector")
		if screen and screen:IsA("GuiBase2d") then
			local bottom = screen.AbsolutePosition.Y + screen.AbsoluteSize.Y
			room = math.min(room, (bottom - overlay.AbsolutePosition.Y) / scale - 4)
		end
		sink.Size = UDim2.fromOffset(roomX, room)
		-- at least LIST_WIDTH wide, so a long name reads in the list even when the button cuts it short; it lines up
		-- with the button's right edge and grows to the left, inside the window
		local listW = math.min(math.max(width, DropdownRules.LIST_WIDTH), roomX - 16)
		local x = math.clamp(right - listW, 8, math.max(8, roomX - 8 - listW))
		-- as many whole options as the roomier side of the button holds, so the list never covers its own button
		local space =
			math.max(room - (top + height + DropdownRules.OFFSET), top - DropdownRules.OFFSET)
		shownRows = DropdownRules.rowsShown(#options, space)
		local listH = math.min(DropdownRules.listHeight(#options, space), room)
		local y = DropdownRules.place(top, height, listH, room)
		list.Position = UDim2.fromOffset(x, y)
		list.Size = UDim2.fromOffset(listW, listH)
	end

	-- (padPops) an open list takes a controller's selection: on the picked option, and B closes only the list
	local function hold(back: () -> ())
		local first = items[pickedId or ""] or items[order[1] or ""]
		if first then
			PadPop.open(list, first.button, back)
			showInView()
		end
	end

	local function setOpen(open: boolean)
		list.Visible = open and #options > 0
		sink.Visible = list.Visible
		down.Rotation = if list.Visible then 180 else 0
		if list.Visible then
			place()
			-- the picked option in view, a whole option at a time
			local index = 0
			for at, option in options do
				if option.id == pickedId then
					index = at
				end
			end
			ScrollPlace.hold(list, function(): number?
				if not list.Visible then
					return nil
				end
				-- asked again each time: the list can grow by a row as the window settles (the 7 inch tablet)
				return DropdownRules.scrollTo(#options, index, shownRows)
					* ScrollPlace.scaleOf(list)
			end)
			showInView()
			hold(function()
				d.close()
			end)
		else
			PadPop.close(list, button)
		end
	end

	button.Activated:Connect(function()
		setOpen(not list.Visible)
	end)
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(showInView)
	sink.Activated:Connect(function()
		setOpen(false)
	end)

	d = {
		button = button,
		setOptions = function(next: { Option })
			options = next
			buildItems()
			drawButton()
			place()
			if PadPop.isOpen(list) then
				hold(d.close)
			end
		end,
		setPicked = function(id: string?)
			pickedId = id
			drawButton()
			drawItems()
		end,
		setSize = function(w: number, h: number, size: number)
			if w == width and h == height and size == textSize then
				return
			end
			width, height, textSize = w, h, size
			button.Size = UDim2.fromOffset(w, h)
			buildItems()
			drawButton()
			place()
		end,
		open = function()
			setOpen(true)
		end,
		close = function()
			setOpen(false)
		end,
		isOpen = function(): boolean
			return list.Visible
		end,
		place = place,
	}
	button.Size = UDim2.fromOffset(width, height)
	drawButton()
	button:GetPropertyChangedSignal("Visible"):Connect(function()
		if not button.Visible then
			setOpen(false)
		end
	end)
	return d
end

return Dropdown
