--!strict
-- MenuFrame: the window frame from Derek's reference menus (switch menuFrame, issue 3557, Derek 2026-12-18: "update
-- game menu ui designs (as in layout not theme) here are some clean designs"). Layout only; the white and pink stays.
--   * The title stands in the middle of the title band with the window's picture on both sides of it and a soft line
--     out from each picture, in place of the left title and the round badge at the band's left.
--   * The body sits on its own inset panel under the band, so the band reads as a title bar over a content panel.
-- It falls back to the old left title (badge shown) whenever the middle layout would not fit or the band holds a
-- piece of a window's own (a timer, a Wash all bar, tabs): those windows were laid out for the left title.
--
--   MenuFrame.dress(w, icon)   once, from Window.new: readies the window; its pictures, lines and panel are built
--                              on the first place() that finds the switch on (nothing while it is off)
--   MenuFrame.place(w)         after Window.fit placed the band and title: lays the frame out for the band's size now
--   MenuFrame.HOME_ATTR        the title's attribute: its left place in the old layout (WindowTabs starts its row there)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local MenuFrame = {}

MenuFrame.FLAG = "menuFrame"
MenuFrame.HOME_ATTR = "HomeX"
MenuFrame.TABS_ATTR = "HoldsTabs" -- (questRoom, issue 5340) the band's: its window's tabs stand in the title's place
MenuFrame.WORDS_FLAG = "tabWords" -- the same switch as UI/WindowTabs (issues 3922 and 3883)

local INSET = 6 -- design px between a side picture and the band's top and bottom
local GAP = 10 -- design px between the title and each picture, and a picture and its line
local EDGE = 14 -- design px kept clear at the band's left end
local CLOSE_GAP = 8 -- design px kept clear before the X or the coins
local LINE_MAX = 120 -- design px: a line no longer than this
local LINE_MIN = 18 -- design px: a shorter line is not drawn
local LINE_HIGH = 6 -- design px
local PANEL_INSET = 8 -- design px between the body panel and the card's sides and bottom
local PANEL_FILL = Color3.fromHex("FCEEF2") -- a shade deeper than the card's cream, warm pink
local PANEL_EDGE = Color3.fromHex("F2C9D8")

-- the band's own pieces: any other shown piece is a window's own, laid out for the left title
local CREST = { "CrestIconL", "CrestIconR", "CrestLineL", "CrestLineR" }
local OWN: { [string]: boolean } = {
	Title = true,
	Coins = true,
	OpenAll = true, -- (crateOpenAll, issue 4589) the Crates window's button, left of the X as the coins are
	CrestIconL = true,
	CrestIconR = true,
	CrestLineL = true,
	CrestLineR = true,
}

-- the pieces of a Window (UI/Window's type) this module reads
type Parts = {
	layer: Frame,
	scale: UIScale,
	card: Frame,
	band: Frame,
	title: TextLabel,
	badge: Frame,
	close: TextButton,
	body: Frame,
	coins: Frame,
}

local function piece(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Visible = false
	f.Parent = parent
	return f
end

local function line(name: string, parent: Instance): Frame
	local f = piece(name, parent)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = Kit.WHITE
	Kit.corner(f, UDim.new(0.5, 0))
	local edge = Kit.stroke(f, 2)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Kit.line()
	return f
end

local function icon(name: string, parent: Instance, art: string): Frame
	local f = piece(name, parent)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	Icons.draw(art, f)
	return f
end

function MenuFrame.on(): boolean
	return LiveFlags.isOn(MenuFrame.FLAG)
end

-- per window (by its band): the picture for the side pictures, whether the pieces are built, and whether place() hid
-- the badge (so turning the switch off shows it again at once)
type State = { art: string, built: boolean, hid: boolean }
local states: { [Frame]: State } = setmetatable({}, { __mode = "k" }) :: any

-- Builds the frame's pieces and hooks the signals that lay it out again. Only once the switch is on: with menuFrame
-- off a window gets no pieces and one hook (Review-QA, PR 3560: an off switch must cost nothing).
local function build(w: Parts, state: State)
	state.built = true
	icon("CrestIconL", w.band, state.art)
	icon("CrestIconR", w.band, state.art)
	line("CrestLineL", w.band)
	line("CrestLineR", w.band)
	local panel = piece("Panel", w.card)
	panel.BackgroundTransparency = 0
	panel.BackgroundColor3 = PANEL_FILL
	panel.ZIndex = 0
	Kit.corner(panel, UDim.new(0, 20))
	local edge = Kit.stroke(panel, 2)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = PANEL_EDGE
	local function again()
		MenuFrame.place(w)
	end
	w.title:GetPropertyChangedSignal("AbsoluteSize"):Connect(again)
	w.title:GetPropertyChangedSignal("Visible"):Connect(again)
	w.title:GetPropertyChangedSignal("Text"):Connect(again)
	w.coins:GetPropertyChangedSignal("Visible"):Connect(again)
	w.band:GetPropertyChangedSignal("AbsoluteSize"):Connect(again)
	w.band.ChildAdded:Connect(again)
	w.close:GetPropertyChangedSignal("AbsolutePosition"):Connect(again)
end

-- Readies a new window, once, from Window.new. The pieces wait for the first place() that finds the switch on.
function MenuFrame.dress(w: Parts, art: string)
	states[w.band] = { art = art, built = false, hid = false }
	-- a window opens without a new fit when its size did not change: the switch may have turned on (or off) since
	w.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		MenuFrame.place(w)
	end)
end

-- A window's own piece in the band (not one of the frame's), shown now.
local function foreign(band: Frame): boolean
	for _, child in band:GetChildren() do
		if child:IsA("GuiObject") and child.Visible and not OWN[child.Name] then
			return true
		end
	end
	return false
end

local function show(band: Frame, on: boolean)
	for _, name in CREST do
		local p = band:FindFirstChild(name)
		if p and p:IsA("GuiObject") then
			(p :: GuiObject).Visible = on
		end
	end
end

local busy: { [Frame]: boolean } = {}

-- Lays the frame out for the band as it is now (Window.fit set the band's height, the title's size and its home).
function MenuFrame.place(w: Parts)
	local band, title = w.band, w.title
	local state = states[band]
	if busy[band] or not state then
		return
	end
	local on = MenuFrame.on() and band.Size.Y.Offset > 0
	if not on and not state.hid then
		-- off, and nothing of the frame is showing: nothing to do (or to build)
		if state.built then
			show(band, false)
			local panel = w.card:FindFirstChild("Panel")
			if panel and panel:IsA("GuiObject") then
				(panel :: GuiObject).Visible = false
			end
		end
		return
	end
	if on and not state.built then
		build(w, state)
	end
	busy[band] = true
	local home = title:GetAttribute(MenuFrame.HOME_ATTR)
	local homeX: number = if typeof(home) == "number" then home else title.Position.X.Offset
	local panel = w.card:FindFirstChild("Panel") :: Frame?
	local high = band.Size.Y.Offset
	if panel then
		panel.Visible = on
		if on then
			panel.Position = UDim2.fromOffset(PANEL_INSET, high + PANEL_INSET / 2)
			panel.Size = UDim2.new(1, -2 * PANEL_INSET, 1, -(high + PANEL_INSET * 1.5))
		end
	end
	-- the band's px per design px (its own pop included), as WindowTabs reads it
	local scale = if on and band.AbsoluteSize.Y > 0 then band.AbsoluteSize.Y / high else 0
	local middle = false
	if on and scale > 0 and title.Visible and not foreign(band) then
		local width = band.AbsoluteSize.X / scale
		local words = title.AbsoluteSize.X / scale
		local right = width
		local stops: { GuiObject } = { w.coins, w.close }
		local button = band:FindFirstChild("OpenAll")
		if button and button:IsA("GuiObject") then
			table.insert(stops, button :: GuiObject)
		end
		for _, stop in stops do
			if stop.Visible and stop.AbsoluteSize.X > 0 then
				right = math.min(right, (stop.AbsolutePosition.X - band.AbsolutePosition.X) / scale)
			end
		end
		right -= CLOSE_GAP
		local centre = width / 2
		local room = math.min(centre - EDGE, right - centre) -- each side of the middle
		local side = math.max(high - 2 * INSET, 24)
		local withIcons = words / 2 + GAP + side
		if words / 2 <= room then
			middle = true
			local icons = withIcons <= room
			local lineW = math.min(LINE_MAX, room - withIcons - GAP)
			local lines = icons and lineW >= LINE_MIN
			title.Position = UDim2.new(0, math.floor(centre - words / 2), 0.5, 0)
			local iconL = band:FindFirstChild("CrestIconL") :: Frame
			local iconR = band:FindFirstChild("CrestIconR") :: Frame
			local lineL = band:FindFirstChild("CrestLineL") :: Frame
			local lineR = band:FindFirstChild("CrestLineR") :: Frame
			local iconAt = words / 2 + GAP + side / 2
			iconL.Size, iconR.Size = UDim2.fromOffset(side, side), UDim2.fromOffset(side, side)
			iconL.Position = UDim2.new(0, centre - iconAt, 0.5, 0)
			iconR.Position = UDim2.new(0, centre + iconAt, 0.5, 0)
			iconL.Visible, iconR.Visible = icons, icons
			local lineAt = withIcons + GAP + lineW / 2
			lineL.Size, lineR.Size =
				UDim2.fromOffset(lineW, LINE_HIGH), UDim2.fromOffset(lineW, LINE_HIGH)
			lineL.Position = UDim2.new(0, centre - lineAt, 0.5, 0)
			lineR.Position = UDim2.new(0, centre + lineAt, 0.5, 0)
			lineL.Visible, lineR.Visible = lines, lines
		end
	end
	if not middle then
		show(band, false)
		-- the old left title, also when the switch went off with the title in the middle (rollback, PR 3560)
		title.Position = UDim2.new(0, homeX, 0.5, 0)
	end
	-- the badge back on when the switch is off or the middle layout does not fit
	w.badge.Visible = not middle and band:GetAttribute(MenuFrame.TABS_ATTR) ~= true
	state.hid = middle
	busy[band] = nil
end

-- The window's picture changed (the CatPass ticket): the side pictures follow the badge.
function MenuFrame.art(w: Parts, art: string)
	local state = states[w.band]
	if state then
		state.art = art -- the pieces may not be built yet
	end
	for _, name in { "CrestIconL", "CrestIconR" } do
		local box = w.band:FindFirstChild(name)
		if box and box:IsA("GuiObject") then
			Icons.draw(art, box :: GuiObject)
		end
	end
end

-- Window.fit just placed the title in the old layout, `left` design px in: that is its home. With tabWords the place
-- comes from that call: a layout signal can centre the title before it is read back, and the middle was then kept as
-- its home (issue 3883, measured in Studio).
function MenuFrame.home(w: Parts, left: number)
	local home = if LiveFlags.isOn(MenuFrame.WORDS_FLAG) then left else w.title.Position.X.Offset
	w.title:SetAttribute(MenuFrame.HOME_ATTR, home)
end

return MenuFrame
