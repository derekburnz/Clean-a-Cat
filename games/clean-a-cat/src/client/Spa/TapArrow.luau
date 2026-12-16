--!strict
-- TapArrow: one small arrow that points down at a thing in the world: the bow to grab (switch bowShow, issue 3326)
-- and the photo camera to tap (switch photoTap, issue 3330). Derek, 2026-12-16: "just show an arrow pointed at the
-- button". Drawn from plain frames (a stem and a turned square for the head) in the hint yellow with the warm berry
-- brown edge, so it needs no upload, draws at every graphics level and over everything. Client only, cosmetic.
--
--   TapArrow.make(px, adornee, lift) -> BillboardGui   an arrow `px` pixels tall whose point is `lift` studs over
--                                                      the adornee's middle; the caller parents it and destroys it
--   TapArrow.bob(gui, lift, by)                        moves the point to `lift + by` studs over the middle
local TapArrow = {}

TapArrow.FILL = Color3.fromRGB(255, 214, 51) -- the hints' yellow (Spa/BowGuide, Spa/BowTable)
TapArrow.INK = Color3.fromHex("662E37") -- warm berry brown (warmTheme)

local function piece(name: string, parent: Instance, order: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BackgroundColor3 = TapArrow.FILL
	frame.BorderSizePixel = 0
	frame.ZIndex = order
	local stroke = Instance.new("UIStroke")
	stroke.Color = TapArrow.INK
	stroke.Thickness = 2
	stroke.Parent = frame
	frame.Parent = parent
	return frame
end

function TapArrow.make(px: number, adornee: Instance, lift: number): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "PH_TapArrow"
	gui.Size = UDim2.fromOffset(px, px)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Active = false
	gui.Adornee = adornee
	-- the box's bottom edge is the point: the box is held half its height over the spot by its own offset
	gui.SizeOffset = Vector2.new(0, 0.5)
	gui.StudsOffsetWorldSpace = Vector3.new(0, lift, 0)
	local stem = piece("Stem", gui, 1)
	stem.Position = UDim2.fromScale(0.5, 0.3)
	stem.Size = UDim2.fromScale(0.26, 0.5)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.3, 0)
	round.Parent = stem
	local head = piece("Head", gui, 2)
	head.Position = UDim2.fromScale(0.5, 0.62)
	head.Size = UDim2.fromScale(0.46, 0.46)
	head.Rotation = 45
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.15, 0)
	corner.Parent = head
	return gui
end

function TapArrow.bob(gui: BillboardGui, lift: number, by: number)
	gui.StudsOffsetWorldSpace = Vector3.new(0, lift + by, 0)
end

return TapArrow
