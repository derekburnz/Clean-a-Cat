--!strict
-- MenuFrame: the window frame from Derek's reference menus (switch menuFrame, issue 3557, Derek 2026-12-18: "update
-- game menu ui designs (as in layout not theme) here are some clean designs"). Layout only; the white and pink stays.
--   * The title stands in the middle of the title band with the window's picture on both sides of it and a soft line
--     out from each picture, in place of the left title and the round badge at the band's left.
--   * The body sits on its own inset panel under the band, so the band reads as a title bar over a content panel.
-- It falls back to the old left title (badge shown) whenever the middle layout would not fit or the band holds a
-- piece of a window's own (a timer, a Wash all bar, tabs): those windows were laid out for the left title.
--
--   MenuFrame.dress(w, icon)   once, from Window.new: adds the pictures, lines and panel (hidden while off)
--   MenuFrame.place(w)         after Window.fit placed the band and title: lays the frame out for the band's size now
--   MenuFrame.HOME_ATTR        the title's attribute: its left place in the old layout (WindowTabs starts its row there)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local MenuFrame = {}

MenuFrame.FLAG = "menuFrame"
MenuFrame.HOME_ATTR = "HomeX"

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

-- Adds the frame's pieces to a new window. All hidden until place() finds the switch on.
function MenuFrame.dress(w: Parts, art: string)
	icon("CrestIconL", w.band, art)
	icon("CrestIconR", w.band, art)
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
	-- a window opens without a new fit when its size did not change: the switch may have turned on since
	w.layer:GetPropertyChangedSignal("Visible"):Connect(again)
	w.title:GetPropertyChangedSignal("AbsoluteSize"):Connect(again)
	w.title:GetPropertyChangedSignal("Visible"):Connect(again)
	w.title:GetPropertyChangedSignal("Text"):Connect(again)
	w.coins:GetPropertyChangedSignal("Visible"):Connect(again)
	w.band:GetPropertyChangedSignal("AbsoluteSize"):Connect(again)
	w.band.ChildAdded:Connect(again)
	w.close:GetPropertyChangedSignal("AbsolutePosition"):Connect(again)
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
	if busy[band] then
		return
	end
	busy[band] = true
	local home = title:GetAttribute(MenuFrame.HOME_ATTR)
	local homeX: number = if typeof(home) == "number" then home else title.Position.X.Offset
	local panel = w.card:FindFirstChild("Panel") :: Frame?
	local high = band.Size.Y.Offset
	local on = MenuFrame.on() and high > 0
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
		for _, stop in { w.coins :: GuiObject, w.close :: GuiObject } do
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
		if on then
			title.Position = UDim2.new(0, homeX, 0.5, 0)
		end
	end
	if on then
		w.badge.Visible = not middle
	end
	busy[band] = nil
end

-- The window's picture changed (the CatPass ticket): the side pictures follow the badge.
function MenuFrame.art(w: Parts, art: string)
	for _, name in { "CrestIconL", "CrestIconR" } do
		local box = w.band:FindFirstChild(name)
		if box and box:IsA("GuiObject") then
			Icons.draw(art, box :: GuiObject)
		end
	end
end

-- Window.fit just placed the title in the old layout: that is its home.
function MenuFrame.home(w: Parts)
	w.title:SetAttribute(MenuFrame.HOME_ATTR, w.title.Position.X.Offset)
end

return MenuFrame
