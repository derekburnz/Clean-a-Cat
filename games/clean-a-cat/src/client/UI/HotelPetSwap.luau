--!strict
-- HotelPetSwap: (switch hotelPets, issue 2001) the tap on the hotel desk's face that shows the player's next spare
-- pet. The face itself is the button, and a small gold arrow on its corner says it can be tapped; both hide while
-- there is only one pet to send, so a lone pet's face is just its picture. Both hotel windows (UI/HotelWindow and
-- UI/HotelRooms) use it, so the two look and work the same.
--
--   HotelPetSwap.make(face, onTap)   the tap area and its arrow inside `face`, hidden
--   HotelPetSwap.set(swap, shown, size)   shows or hides both; `size` is the tap area's side in design px, the
--                                         face or a finger's size, whichever is bigger
local Kit = require(script.Parent:WaitForChild("Kit"))

local HotelPetSwap = {}

local ARROW = 0.44 -- of the face: big enough to read as a button on the smallest desk face
local OVER = 6 -- design px the arrow hangs past the face's corner

export type Swap = { button: TextButton, arrow: Frame }

function HotelPetSwap.make(face: GuiObject, onTap: () -> ()): Swap
	local button = Instance.new("TextButton")
	button.Name = "NextPet"
	button.BackgroundTransparency = 1
	button.Text = ""
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position = UDim2.fromScale(0.5, 0.5)
	button.Size = UDim2.fromScale(1, 1)
	button.ZIndex = 5
	button.Visible = false
	button:SetAttribute("Says", "Next pet")
	button.Parent = face
	button.Activated:Connect(function()
		onTap()
	end)

	local arrow = Instance.new("Frame")
	arrow.Name = "NextPetArrow"
	arrow.AnchorPoint = Vector2.new(1, 1)
	arrow.Position = UDim2.new(1, OVER, 1, OVER)
	arrow.Size = UDim2.fromScale(ARROW, ARROW)
	arrow.BackgroundColor3 = Kit.GOLD
	arrow.ZIndex = 6
	arrow.Visible = false
	arrow.Parent = face
	Kit.corner(arrow, UDim.new(0.5, 0))
	Kit.stroke(arrow, 3)
	local glyph = Instance.new("TextLabel")
	glyph.Name = "Glyph"
	glyph.BackgroundTransparency = 1
	glyph.Size = UDim2.fromScale(1, 1)
	glyph.Font = Kit.FONT
	glyph.Text = ">"
	glyph.TextScaled = true
	glyph.TextColor3 = Kit.INK
	glyph.ZIndex = 7
	glyph.Parent = arrow
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0.1, 0), UDim.new(0.1, 0)
	pad.Parent = glyph
	return { button = button, arrow = arrow }
end

function HotelPetSwap.set(swap: Swap, shown: boolean, size: number)
	swap.button.Size = UDim2.fromOffset(size, size)
	swap.button.Visible = shown
	swap.arrow.Visible = shown
end

return HotelPetSwap
