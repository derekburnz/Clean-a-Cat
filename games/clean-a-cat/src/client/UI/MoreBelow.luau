--!strict
-- MoreBelow (issue 2764, switch edgeRoom): a small round ink mark with a white arrow pointing down at the foot of a
-- scrolling list or panel, shown while more waits below and gone at the end. A picture, no words, so a child who
-- cannot read still sees the list goes on. It takes no taps: a drag over it still scrolls the list.
-- The list is wrapped in a holder of its own (no layout inside), so the mark can sit over the list's foot while the
-- list's parent keeps its own layout. Rules in shared/MoreBelowRules.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Kit = require(script.Parent:WaitForChild("Kit"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MoreBelowRules = require(Shared:WaitForChild("MoreBelowRules"))

local MoreBelow = {}

MoreBelow.FLAG = MoreBelowRules.FLAG
MoreBelow.SIZE = 24 -- design px: the mark's round
MoreBelow.GAP = 3 -- design px round the mark in its strip

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Active = false
	f.Parent = parent
	return f
end

-- The arrow: two short white bars meeting at a point below the round's middle.
local function arrow(parent: Instance, side: number, z: number)
	local length = math.floor(side * 0.42)
	local thick = math.max(3, math.floor(side * 0.13))
	local reach = math.floor(length * 0.34)
	for i, turn in { 45, -45 } do
		local bar = frame(`Bar{i}`, parent)
		bar.BackgroundTransparency = 0
		bar.BackgroundColor3 = Kit.WHITE
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Size = UDim2.fromOffset(length, thick)
		bar.Rotation = turn
		-- "\" on the left and "/" on the right make a V
		bar.Position = UDim2.new(0.5, if i == 1 then -reach else reach, 0.5, 0)
		bar.ZIndex = z
		Kit.corner(bar, UDim.new(0.5, 0))
	end
end

-- Wraps `scroll` in a holder named `name` under `parent`, taking the scroll's LayoutOrder; the caller sizes the holder
-- (the scroll fills it). `right` is design px kept clear at the right for the scroll bar, where the mark sits over the
-- list's lower right corner (a grid with room beside its tiles). nil gives the mark a strip of its own at the middle
-- of the holder's foot: while it shows, the list gives up that strip, so the mark never covers a line of centred
-- words (the caller gives the holder the panel's look). Returns the holder and a function that checks the mark again.
-- With the switch off the mark never shows and the list fills the holder, so the look is unchanged.
-- `keep` (with `right`; switch looksFill, issue 3516): the list keeps the set height its caller gives it and the holder
-- follows it, so Window's windowBig, which grows only lists of a set height, can grow it into the room left in the card.
function MoreBelow.wrap(
	scroll: ScrollingFrame,
	name: string,
	parent: Instance,
	right: number?,
	keep: boolean?
): (Frame, () -> ())
	local holder = frame(name, parent)
	holder.LayoutOrder = scroll.LayoutOrder
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.Position = UDim2.new()
	scroll.Parent = holder
	local kept = keep == true and right ~= nil
	if kept then
		-- the holder takes the list's height by itself (Window's menuEdgeFit leaves a box of automatic size alone)
		holder.Size = UDim2.fromScale(1, 0)
		holder.AutomaticSize = Enum.AutomaticSize.Y
	end

	local mark = frame("MoreBelow", holder)
	if right then
		mark.AnchorPoint = Vector2.new(1, 1)
		mark.Position = UDim2.new(1, -right, 1, -4)
	else
		mark.AnchorPoint = Vector2.new(0.5, 1)
		mark.Position = UDim2.new(0.5, 0, 1, -MoreBelow.GAP)
	end
	mark.Size = UDim2.fromOffset(MoreBelow.SIZE, MoreBelow.SIZE)
	mark.BackgroundTransparency = 0
	mark.BackgroundColor3 = Kit.INK
	mark.ZIndex = scroll.ZIndex + 5
	mark.Visible = false
	Kit.corner(mark, UDim.new(0.5, 0))
	Kit.stroke(mark, 2).Color = Kit.WHITE
	arrow(mark, MoreBelow.SIZE, mark.ZIndex + 1)

	local strip = if right then 0 else MoreBelow.SIZE + 2 * MoreBelow.GAP
	local function update()
		-- on-screen px per design px, from the mark's own drawn size (the window's UIScale)
		local k = if mark.AbsoluteSize.Y > 0 then mark.AbsoluteSize.Y / MoreBelow.SIZE else 1
		local more = LiveFlags.isOn(MoreBelow.FLAG)
			and MoreBelowRules.more(
				scroll.AbsoluteCanvasSize.Y,
				scroll.AbsoluteWindowSize.Y,
				scroll.CanvasPosition.Y,
				k
			)
		mark.Visible = more
		if kept then
			return -- (looksFill) the mark sits over the list's corner: the list keeps its own set height
		end
		local size = if more then UDim2.new(1, 0, 1, -strip) else UDim2.fromScale(1, 1)
		if scroll.Size ~= size then
			scroll.Size = size
		end
	end
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(update)
	scroll:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(update)
	scroll:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(update)
	mark:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	task.defer(update)
	return holder, update
end

return MoreBelow
