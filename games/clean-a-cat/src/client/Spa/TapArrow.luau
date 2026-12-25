--!strict
-- TapArrow: one small arrow that points down at a thing in the world: the bow to grab (switch bowShow, issue 3326)
-- and the photo camera to tap (switch photoTap, issue 3330). Derek, 2026-12-16: "just show an arrow pointed at the
-- button". Drawn from plain frames (a stem and a turned square for the head) in the hint yellow with the warm berry
-- brown edge, so it needs no upload, draws at every graphics level and over everything. Client only, cosmetic.
--
--   TapArrow.make(px, adornee, lift, why) -> BillboardGui   an arrow `px` pixels tall whose point is `lift` studs
--                                                      over the adornee's middle; the caller parents it and destroys
--                                                      it. `why`: can it be done now, is it done (ArrowGateRules)
--   TapArrow.bob(gui, lift, by)                        moves the point to `lift + by` studs over the middle
--   TapArrow.mayShow(gui) -> boolean                   (tapArrow) false while the player is out of the wash view, and
--                                                      (arrowGate) once the arrow's `why` says so
--
-- (switch tapArrow, issue 3918; Derek, 2026-12-22: "floating arrow staying in tub i think from the bow tutorial arrow
-- make the arrow better and actually dissapear when step or wash is done/give up on", then "same with fixing camera
-- arrow") The drawn arrow read as a diamond on a stick, so the arrow is the game's own Pointer picture turned to point
-- down, as the arrow over the cat to take is (Effects/PickupPointer). It shows in the wash view only, and Spa/BowTable
-- takes the bow's away with the bow: it used to stay on the hidden bow when the step ended with no drag (Give up).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArrowGateRules = require(Shared:WaitForChild("ArrowGateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local TapArrow = {}

TapArrow.FLAG = "tapArrow"
TapArrow.PX = 58 -- the picture's box on the screen
TapArrow.TIP = 0.04 -- of the box: the clear edge under the picture's tip, so the tip lands on the spot
local VIEW_FLAG = "washView" -- ScrubController's: every cat in the tub is washed in the close-up view

TapArrow.FILL = Color3.fromRGB(255, 214, 51) -- the hints' yellow (Spa/BowGuide, Spa/BowTable)
TapArrow.INK = Color3.fromHex("662E37") -- warm berry brown (warmTheme)

-- (arrowGate) each arrow's Why, for as long as the arrow is there
local whys: { [BillboardGui]: ArrowGateRules.Why } = setmetatable({}, { __mode = "k" }) :: any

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

function TapArrow.make(
	px: number,
	adornee: Instance,
	lift: number,
	why: ArrowGateRules.Why
): BillboardGui
	local gui = Instance.new("BillboardGui")
	whys[gui] = why
	gui.Name = "PH_TapArrow"
	gui.Size = UDim2.fromOffset(px, px)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Active = false
	gui.Adornee = adornee
	-- the box's bottom edge is the point: the box is held half its height over the spot by its own offset
	gui.SizeOffset = Vector2.new(0, 0.5)
	gui.StudsOffsetWorldSpace = Vector3.new(0, lift, 0)
	if LiveFlags.isOn(TapArrow.FLAG) then
		gui.Size = UDim2.fromOffset(TapArrow.PX, TapArrow.PX)
		gui.SizeOffset = Vector2.new(0, 0.5 - TapArrow.TIP)
		local box = Instance.new("Frame")
		box.Name = "IconBox"
		box.BackgroundTransparency = 1
		box.Size = UDim2.fromScale(1, 1)
		box.Rotation = -90 -- the picture points left
		box.Parent = gui
		local UI = ((script.Parent :: Instance).Parent :: Instance):WaitForChild("UI")
		local Icons = require(UI:WaitForChild("HUD"):WaitForChild("Icons")) :: any
		Icons.draw("Pointer", box)
		return gui
	end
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

-- (tapArrow) An arrow over a wash step's thing shows in the close-up only: a player who walked away, gave the cat up
-- or finished sees none, whatever is left in the tub.
function TapArrow.mayShow(gui: BillboardGui): boolean
	if not ArrowGateRules.may(whys[gui], LiveFlags.isOn) then
		return false
	end
	if not LiveFlags.isOn(TapArrow.FLAG) or not LiveFlags.isOn(VIEW_FLAG) then
		return true
	end
	local WashView = require(script.Parent:WaitForChild("WashView")) :: any
	return WashView.active()
end

return TapArrow
