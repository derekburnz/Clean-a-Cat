--!strict
-- HelperLookCard: how a hired helper looks (issue 1747, switch helperLooks). Opened from the outfit button on the
-- helper's picture in the Helpers window, never by itself.
--
--   HelperLookCard.build(root)                    makes the window once and returns its layer ("HelperLook")
--   HelperLookCard.show(id, name, looks, look, smock)  fills it for helper `id`: the looks on offer (those in Assets),
--                                                 and the look and smock colour shown now
--   HelperLookCard.setPreview(fn)                 fn(look, smock) gives a Model to draw a look with when it has no
--                                                 picture (HelperLookController; none in the UI gate)
--   HelperLookCard.onPick(fn)                     fn(id, look, smock) when a look or a colour is tapped
--
-- Pictures only: a grid of faces, the one shown now with a gold edge, then a row of colour dots for the smock. A tap
-- asks at once and the card stays open, so a child can try looks; the edge moves only when the server's
-- HelperLook_<id> and HelperSmock_<id> come back. UI never fires remotes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HelperLookRules = require(Shared:WaitForChild("HelperLookRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Window = require(script.Parent:WaitForChild("Window"))

local HelperLookCard = {}

HelperLookCard.WINDOW = HelperLookRules.WINDOW

local SCREEN_MARGIN = 64
local MIN_TAP = 44 -- real px
local NOW_EDGE = Color3.fromHex("E8A21A") -- the gold edge of "now" (the Check in card's)
local FACE_FILL = Color3.fromHex("FFF6EC")

local SIZES = {
	full = {
		width = 620,
		band = 72,
		title = 34,
		badge = 96,
		pad = 20,
		face = 112,
		gap = 12,
		dot = 64,
		perRow = 5,
	},
	short = {
		width = 640,
		band = 56,
		title = 28,
		badge = 80,
		pad = 10,
		face = 76,
		gap = 8,
		dot = 48,
		perRow = 9,
	},
}
type Sizes = typeof(SIZES.full)

type Parts = {
	window: any,
	pad: UIPadding,
	faces: Frame,
	facesGrid: UIGridLayout,
	dots: Frame,
	dotsList: UIListLayout,
}

local parts: Parts? = nil
local workerId: string? = nil
local helperName = ""
local offered: { string } = {}
local shownLook = ""
local shownSmock = HelperLookRules.DEFAULT_SMOCK
local preview: ((look: string, smock: string) -> Model?)? = nil
local pickListeners: { (id: string, look: string, smock: string) -> () } = {}

local function screenWidth(scale: number): number
	local camera = Workspace.CurrentCamera
	local real = if camera then camera.ViewportSize.X else 1280
	return real / scale
end

local function pick(look: string, smock: string)
	local id = workerId
	if id == nil then
		return
	end
	for _, listener in pickListeners do
		task.spawn(listener, id, look, smock)
	end
end

-- A look's picture: its Icons picture when there is one, else the model itself in a ViewportFrame.
local function drawFace(look: string, parent: GuiObject)
	if Icons.IMAGES[HelperLookRules.picture(look)] then
		local pic = Instance.new("Frame")
		pic.Name = "Pic"
		pic.BackgroundTransparency = 1
		pic.AnchorPoint = Vector2.new(0.5, 0.5)
		pic.Position = UDim2.fromScale(0.5, 0.5)
		pic.Size = UDim2.fromScale(0.86, 0.86)
		pic.Parent = parent
		Icons.draw(HelperLookRules.picture(look), pic)
		return
	end
	local model = if preview then preview(look, shownSmock) else nil
	if model == nil then
		local pic = Instance.new("Frame")
		pic.Name = "Pic"
		pic.BackgroundTransparency = 1
		pic.AnchorPoint = Vector2.new(0.5, 0.5)
		pic.Position = UDim2.fromScale(0.5, 0.5)
		pic.Size = UDim2.fromScale(0.7, 0.7)
		pic.Parent = parent
		Icons.draw("Helper", pic)
		return
	end
	local view = Instance.new("ViewportFrame")
	view.Name = "View"
	view.BackgroundTransparency = 1
	view.Size = UDim2.fromScale(1, 1)
	view.Ambient = Color3.fromRGB(200, 200, 200)
	view.LightColor = Color3.new(1, 1, 1)
	view.Parent = parent
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.Parent = view
	view.CurrentCamera = camera
	model:PivotTo(CFrame.new())
	model.Parent = view
	-- head and shoulders: the top third of the model, seen from its front
	local box, size = model:GetBoundingBox()
	local focus = box.Position + Vector3.new(0, size.Y * 0.3, 0)
	local front = model:GetPivot().LookVector
	camera.CFrame = CFrame.lookAt(focus + front * (size.Y * 1.6), focus)
end

local function redraw()
	local p = parts
	if p == nil then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	local width = math.min(s.width, screenWidth(scale) - SCREEN_MARGIN)
	Window.fit(p.window, width, s.band, s.title, s.badge)
	local pad = UDim.new(0, s.pad)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		pad, pad, pad, pad
	p.window.title.Text = helperName
	local tap = math.ceil(MIN_TAP / scale)
	local inner = width - 2 * s.pad
	local face =
		math.max(tap, math.min(s.face, math.floor((inner - (s.perRow - 1) * s.gap) / s.perRow)))

	for _, child in p.faces:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	p.facesGrid.CellSize = UDim2.fromOffset(face, face)
	p.facesGrid.CellPadding = UDim2.fromOffset(s.gap, s.gap)
	local rows = math.max(1, math.ceil(#offered / s.perRow))
	p.faces.Size = UDim2.new(1, 0, 0, rows * face + (rows - 1) * s.gap + 8)
	for index, look in offered do
		local button = Instance.new("TextButton")
		button.Name = look
		button.LayoutOrder = index
		button.Text = ""
		button.AutoButtonColor = true
		button.BackgroundColor3 = FACE_FILL
		button:SetAttribute("Says", look)
		Kit.corner(button, UDim.new(0.5, 0))
		local edge = Kit.stroke(button, if look == shownLook then 6 else 3)
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Color = if look == shownLook then NOW_EDGE else Kit.LINE_STRONG
		button.ClipsDescendants = true
		button.Parent = p.faces
		drawFace(look, button)
		button.Activated:Connect(function()
			pick(look, shownSmock)
		end)
	end

	for _, child in p.dots:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local dot = math.max(tap, s.dot)
	p.dots.Size = UDim2.new(1, 0, 0, dot + 8)
	p.dotsList.Padding = UDim.new(0, s.gap + 4)
	for index, smock in HelperLookRules.SMOCKS do
		local button = Instance.new("TextButton")
		button.Name = smock
		button.LayoutOrder = index
		button.Text = ""
		button.Size = UDim2.fromOffset(dot, dot)
		button.BackgroundColor3 = HelperLookRules.color(smock)
		button:SetAttribute("Says", `{smock} smock`)
		Kit.corner(button, UDim.new(0.5, 0))
		local edge = Kit.stroke(button, if smock == shownSmock then 6 else 3)
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Color = if smock == shownSmock then NOW_EDGE else Kit.INK
		button.Parent = p.dots
		local smockPic = HelperLookRules.smockPicture(smock)
		if Icons.IMAGES[smockPic] then
			-- a helper in that smock, on the colour, so the dot shows what it does
			local pic = Instance.new("Frame")
			pic.Name = "Pic"
			pic.BackgroundTransparency = 1
			pic.AnchorPoint = Vector2.new(0.5, 0.5)
			pic.Position = UDim2.fromScale(0.5, 0.5)
			pic.Size = UDim2.fromScale(0.86, 0.86)
			pic.Parent = button
			Icons.draw(smockPic, pic)
			button.ClipsDescendants = true
		end
		if smock == shownSmock and not Icons.IMAGES[smockPic] then
			-- with a picture the gold edge alone marks it, so the tick never covers the helper
			local tick = Instance.new("Frame")
			tick.Name = "Tick"
			tick.BackgroundTransparency = 1
			tick.AnchorPoint = Vector2.new(0.5, 0.5)
			tick.Position = UDim2.fromScale(0.5, 0.5)
			tick.Size = UDim2.fromScale(0.55, 0.55)
			tick.Parent = button
			Icons.draw("Check", tick)
		end
		button.Activated:Connect(function()
			pick(shownLook, smock)
		end)
	end
end

function HelperLookCard.show(
	id: string,
	name: string,
	looks: { string },
	look: string,
	smock: string
)
	workerId, helperName, offered, shownLook, shownSmock = id, name, looks, look, smock
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
end

function HelperLookCard.shownFor(): string?
	local p = parts
	return if p and p.window.layer.Visible then workerId else nil
end

function HelperLookCard.setPreview(fn: (look: string, smock: string) -> Model?)
	preview = fn
end

function HelperLookCard.onPick(fn: (id: string, look: string, smock: string) -> ())
	table.insert(pickListeners, fn)
end

function HelperLookCard.build(root: Instance): Frame
	local window = Window.new(HelperLookCard.WINDOW, "", "Brush", root)
	window.close.Activated:Connect(function()
		window.layer.Visible = false
	end)

	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.Padding = UDim.new(0, 12)
	stack.HorizontalAlignment = Enum.HorizontalAlignment.Center
	stack.Parent = window.body

	local faces = Instance.new("Frame")
	faces.Name = "Faces"
	faces.LayoutOrder = 1
	faces.BackgroundTransparency = 1
	faces.Parent = window.body
	local facesGrid = Instance.new("UIGridLayout")
	facesGrid.SortOrder = Enum.SortOrder.LayoutOrder
	facesGrid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	facesGrid.Parent = faces

	local dots = Instance.new("Frame")
	dots.Name = "Dots"
	dots.LayoutOrder = 2
	dots.BackgroundTransparency = 1
	dots.Parent = window.body
	local dotsList = Instance.new("UIListLayout")
	dotsList.FillDirection = Enum.FillDirection.Horizontal
	dotsList.SortOrder = Enum.SortOrder.LayoutOrder
	dotsList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	dotsList.VerticalAlignment = Enum.VerticalAlignment.Center
	dotsList.Parent = dots

	parts = {
		window = window,
		pad = pad,
		faces = faces,
		facesGrid = facesGrid,
		dots = dots,
		dotsList = dotsList,
	}
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.layer.Visible then
			redraw()
		end
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. HelperLookRules.FLAG)
		:Connect(function()
			if not LiveFlags.isOn(HelperLookRules.FLAG) then
				window.layer.Visible = false
			end
		end)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	redraw()
	return window.layer
end

return HelperLookCard
