--!strict
-- ButtonPic (issue 4263): a picture on the left inside a button that showed only words, so a child who cannot read
-- still sees what the button does (project rule: the UI works from pictures alone; vault page text-only-for-kids).
-- The picture stands 8 design px from the button's left edge and the words move right to make room, as Suds's
-- bubble button does (issue 2299). Each window that uses it has its own switch and passes whether it is on.
--
--   ButtonPic.set(button, name, side) -> padLeft   draws the picture `name` (an Icons name) `side` design px square,
--                                                  or takes it away when `name` is nil; returns how far the words
--                                                  moved right (the padding moves the button's other children too:
--                                                  a count on a corner goes back by this much)
--   ButtonPic.width(text, textSize, side)          the least width, in design px, for `text` beside the picture
--   ButtonPic.side(high)                           the picture's side for a button `high` design px tall
--   ButtonPic.fit(text, textSize, side, wide, floor) the text size at which `text` fits beside the picture, or nil
--   ButtonPic.fitSmall(...)                        as fit, trying the smallest picture too: the size and the side
--
-- Pictures only: it adds no press and changes no words.
local TextService = game:GetService("TextService")

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local ButtonPic = {}

ButtonPic.PIC = "ButtonPic"
ButtonPic.PAD = "ButtonPicPad"
ButtonPic.EDGE = 8 -- design px from the button's left edge to the picture
ButtonPic.GAP = 6 -- design px between the picture and the words' room
local DRAWN = "ButtonPicName"

function ButtonPic.set(button: GuiButton, name: string?, side: number): number
	local pic = button:FindFirstChild(ButtonPic.PIC) :: Frame?
	local pad = button:FindFirstChild(ButtonPic.PAD) :: UIPadding?
	if name == nil then
		if pic then
			pic.Visible = false
		end
		if pad then
			pad.PaddingLeft = UDim.new(0, 0)
		end
		return 0
	end
	if pic == nil then
		local made = Instance.new("Frame")
		made.Name = ButtonPic.PIC
		made.BackgroundTransparency = 1
		made.BorderSizePixel = 0
		made.AnchorPoint = Vector2.new(0, 0.5)
		made.Active = false
		made.Parent = button
		pic = made
	end
	if pad == nil then
		local made = Instance.new("UIPadding")
		made.Name = ButtonPic.PAD
		made.Parent = button
		pad = made
	end
	local p, u = pic :: Frame, pad :: UIPadding
	if p:GetAttribute(DRAWN) ~= name then
		p:SetAttribute(DRAWN, name)
		Icons.draw(name, p)
	end
	local padLeft = side + ButtonPic.GAP
	p.Visible = true
	p.ZIndex = button.ZIndex + 1
	p.Size = UDim2.fromOffset(side, side)
	u.PaddingLeft = UDim.new(0, padLeft)
	-- the padding moves children too: put the picture back at EDGE from the button's own left edge
	p.Position = UDim2.new(0, ButtonPic.EDGE - padLeft, 0.5, 0)
	return padLeft
end

-- 1.2 on the words: a device draws them a little wider than they measure, and their outline takes room too.
function ButtonPic.width(text: string, textSize: number, side: number): number
	local words = TextService:GetTextSize(text, textSize, Kit.FONT, Vector2.new(10000, 1000)).X
	return math.ceil(ButtonPic.EDGE + side + ButtonPic.GAP + words * 1.2 + ButtonPic.EDGE)
end

-- The picture's side for a button `high` design px tall: clear of the face's edge and lip, never over 26.
function ButtonPic.side(high: number): number
	return math.clamp(high - 18, 16, 26)
end

-- The largest text size from `textSize` down to `floor` at which `text` fits beside the picture in a button
-- `wide` design px across, or nil when even `floor` does not fit (the words then stay alone).
function ButtonPic.fit(
	text: string,
	textSize: number,
	side: number,
	wide: number,
	floor: number
): number?
	for size = textSize, floor, -1 do
		if ButtonPic.width(text, size, side) <= wide then
			return size
		end
	end
	return nil
end

-- As fit, and where the words do not fit beside a picture `side` across, once more with the smallest picture (16):
-- a small phone's narrow button gets a smaller picture before none. Returns the text size (or nil) and the side.
function ButtonPic.fitSmall(
	text: string,
	textSize: number,
	side: number,
	wide: number,
	floor: number
): (number?, number)
	local size = ButtonPic.fit(text, textSize, side, wide, floor)
	if size == nil and side > 16 then
		return ButtonPic.fit(text, textSize, 16, wide, floor), 16
	end
	return size, side
end

return ButtonPic
