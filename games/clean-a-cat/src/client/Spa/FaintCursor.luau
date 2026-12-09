--!strict
-- FaintCursor (switch faintCursor, issue 2590): while the wash tool stands in for the mouse cursor (ToolOnCat, switch
-- washTool), the plain cursor no longer vanishes. Derek on dev, 2026-12-09: "I don't like how the player cursor
-- completely dissapears make it just more transparent so they can see the equipment". Roblox cannot fade its own
-- cursor, so ToolOnCat still hides it and this draws a half see-through copy of the arrow at the pointer, over the
-- tool. Client only and cosmetic: it never takes a click (not Active, not a button), so the wash and the buttons
-- under it work as before.
--
--   FaintCursor.FLAG          the switch key
--   FaintCursor.show(on)      draw the faint arrow at the pointer (true) or take it away (false)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local FaintCursor = {}

FaintCursor.FLAG = "faintCursor"

-- Roblox's own arrow, from the client's built-in textures, so nothing needs uploading. The picture is centred on
-- the pointer, the way Roblox draws its cursor images.
local ARROW = "rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png"
local SIZE = 64
local SEE_THROUGH = 0.55 -- the tool under it stays in view
-- a small ring in its place if the arrow picture has not loaded LOAD_WAIT seconds after it first shows, so the
-- pointer never vanishes again
local LOAD_WAIT = 2
local RING = 10
local RING_SEE_THROUGH = 0.45

local gui: ScreenGui? = nil
local arrow: ImageLabel? = nil
local ring: Frame? = nil
local follow: RBXScriptConnection? = nil

local function build(): ScreenGui?
	local have = gui
	if have and have.Parent then
		return have
	end
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return nil
	end
	local screen = Instance.new("ScreenGui")
	screen.Name = "FaintCursor"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true -- GetMouseLocation counts from the very top of the window
	screen.DisplayOrder = 1000 -- over every window, as the real cursor is
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Enabled = false

	local image = Instance.new("ImageLabel")
	image.Name = "Arrow"
	image.BackgroundTransparency = 1
	image.Image = ARROW
	image.ImageTransparency = SEE_THROUGH
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Size = UDim2.fromOffset(SIZE, SIZE)
	image.Active = false
	image.Parent = screen

	local dot = Instance.new("Frame")
	dot.Name = "Ring"
	dot.BackgroundTransparency = 1
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Size = UDim2.fromOffset(RING, RING)
	dot.Active = false
	dot.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = dot
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Thickness = 2
	stroke.Transparency = RING_SEE_THROUGH
	stroke.Parent = dot
	dot.Parent = screen

	screen.Parent = playerGui
	gui = screen
	arrow = image
	ring = dot
	task.delay(LOAD_WAIT, function()
		if not image.IsLoaded then
			image.Visible = false
			dot.Visible = true
		end
	end)
	return screen
end

local function moveTo()
	local at = UserInputService:GetMouseLocation()
	local position = UDim2.fromOffset(at.X, at.Y)
	local image = arrow
	if image then
		image.Position = position
	end
	local dot = ring
	if dot then
		dot.Position = position
	end
end

function FaintCursor.show(on: boolean)
	if not on then
		local connection = follow
		follow = nil
		if connection then
			connection:Disconnect()
		end
		local screen = gui
		if screen then
			screen.Enabled = false
		end
		return
	end
	local screen = build()
	if screen == nil then
		return
	end
	moveTo()
	screen.Enabled = true
	if follow == nil then
		follow = RunService.RenderStepped:Connect(moveTo)
	end
end

return FaintCursor
