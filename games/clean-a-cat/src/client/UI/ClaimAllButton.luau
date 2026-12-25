--!strict
-- ClaimAllButton (issue 3512, switch claimAllMiddle, off by default): the one Claim all look for every window that
-- has one. Derek, 2026-12-17: "claim all inside quests menu looks cutoff and a little odd just being its own row and
-- button in a corner maybe centre it" and "index rewards is missing a claim all button". A green button with the gift
-- picture and "Claim all", centred in its row, with the red count on its corner. The row keeps ROOM design px above
-- the button so the count is never cut by the window's scroller.
--
--   ClaimAllButton.isOn()                                  the switch (and claimAll itself) on
--   ClaimAllButton.height(tap)                             the row's height for a button `tap` high
--   ClaimAllButton.draw(parent, order, tap, waiting, fn)   draws the row (a Frame named ClaimAllRow) and returns it
--   ClaimAllButton.topOn()                                 (claimAllTop) the Index's Claim all sits in its top row
--   ClaimAllButton.topWidth(tap)                           the compact button's width, its contents measured
--   ClaimAllButton.drawTop(parent, order, tap, h, waiting, fn, bare)  the compact button (a Frame named ClaimAllTop,
--                                                          topWidth(tap) wide and h tall) with its red count inside;
--                                                          `bare` (questClaimRow) leaves the words out where a row
--                                                          has no room for them: the gift and the count, bareWidth wide
--   ClaimAllButton.drawThin(parent, order, tap, h, waiting, fn)  (indexThin) the compact button drawn only h tall,
--                                                          topWidth(h) wide, while its tap stays `tap` tall
--   ClaimAllButton.bareWidth(tap)                          the bare compact button's width
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClaimAllRules = require(Shared:WaitForChild("ClaimAllRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local QuestTabsViewRules = require(Shared:WaitForChild("QuestTabsViewRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local ClaimAllButton = {}

ClaimAllButton.FLAG = "claimAllMiddle"
ClaimAllButton.FILL = Color3.fromHex("4FCF93") -- the Quests window's green Go and Claim
ClaimAllButton.DOT_FILL = Color3.fromHex("E5484D") -- the red "waits" dot
ClaimAllButton.DOT = 26 -- design px
ClaimAllButton.WIDTH = 240 -- design px
ClaimAllButton.ROOM = 12 -- design px above the button for the top half of the red count
ClaimAllButton.TEXT = 24
-- (claimAllTop, issue 3597) Derek, 2026-12-19: "add claim all to top right of index instead of in its own row"
ClaimAllButton.TOP_FLAG = "claimAllTop"
ClaimAllButton.TOP_EDGE = 12 -- design px: room each side of the top button's contents (and its outline)
ClaimAllButton.BARE_EDGE = 7 -- design px: the same for the bare button (questClaimRow), which fits a phone's tab row

function ClaimAllButton.isOn(): boolean
	return LiveFlags.isOn(ClaimAllButton.FLAG) and LiveFlags.isOn(ClaimAllRules.FLAG)
end

function ClaimAllButton.topOn(): boolean
	return ClaimAllButton.isOn() and LiveFlags.isOn(ClaimAllButton.TOP_FLAG)
end

function ClaimAllButton.height(tap: number): number
	return tap + ClaimAllButton.ROOM
end

local function picSize(tap: number): number
	return math.floor(tap * 0.62)
end

-- (claimAllTop) the compact button's width: the gift picture, "Claim all" as drawn and the red count, side by side
function ClaimAllButton.topWidth(tap: number): number
	local words = game:GetService("TextService"):GetTextSize(
		ClaimAllRules.LABEL,
		ClaimAllButton.TEXT,
		Kit.FONT,
		Vector2.new(10000, 1000)
	).X
	-- 1.2 on the words for the outline and a real device drawing them a little wider than they measure
	return math.ceil(
		picSize(tap) + words * 1.2 + ClaimAllButton.DOT + 6 * 2 + ClaimAllButton.TOP_EDGE * 2
	)
end

-- (questClaimRow, issue 3780) the compact button with no words: the gift picture and the red count
function ClaimAllButton.bareWidth(tap: number): number
	return math.ceil(picSize(tap) + ClaimAllButton.DOT + 6 + ClaimAllButton.BARE_EDGE * 2)
end

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function button(
	parent: Instance,
	tap: number,
	waiting: number,
	inline: boolean,
	bare: boolean?
): TextButton
	local b = Instance.new("TextButton")
	b.Name = "ClaimAll"
	b.AutoButtonColor = true
	b.BackgroundColor3 = ClaimAllButton.FILL
	b.Text = ""
	b:SetAttribute("Says", `Claim all {waiting}`)
	Kit.corner(b, UDim.new(0, 14))
	local edge = Kit.stroke(b, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	b.Parent = parent

	local inside = frame("Row", b)
	inside.Size = UDim2.fromScale(1, 1)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = inside
	local pic = frame("Pic", inside)
	pic.LayoutOrder = 1
	local side = picSize(tap)
	pic.Size = UDim2.fromOffset(side, side)
	Icons.draw("Gift", pic)
	local label = Kit.outlined("Label", inside)
	label.LayoutOrder = 2
	label.TextSize = ClaimAllButton.TEXT
	label.Text = ClaimAllRules.LABEL
	label.Visible = bare ~= true

	-- the red count, half over the button's top right corner, inside the row's ROOM; (claimAllTop) inline after the
	-- words, so nothing pokes out of a row that has no room above it
	local d = frame("Dot", if inline then inside else b)
	if inline then
		d.LayoutOrder = 3
	else
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		d.Position = UDim2.new(1, -6, 0, 2)
	end
	d.Size = UDim2.fromOffset(ClaimAllButton.DOT, ClaimAllButton.DOT)
	d.BackgroundTransparency = 0
	d.BackgroundColor3 = ClaimAllButton.DOT_FILL
	d.ZIndex = 5
	Kit.corner(d, UDim.new(0.5, 0))
	Kit.stroke(d, 2).Color = Kit.WHITE
	local count = Instance.new("TextLabel")
	count.Name = "Count"
	count.BackgroundTransparency = 1
	count.Font = Kit.FONT
	count.TextColor3 = Kit.WHITE
	-- (issue 3623) the count keeps its size at a larger Roblox text size: "9+" must stay inside the round dot
	count.TextSize = Kit.keepText(math.floor(ClaimAllButton.DOT * 0.6))
	Kit.keepSmall(count, math.floor(ClaimAllButton.DOT * 0.6)) -- (bigTextTrue, issue 4512)
	count.TextXAlignment = Enum.TextXAlignment.Center
	count.Size = UDim2.fromScale(1, 1)
	count.ZIndex = 6
	count.Text = QuestTabsViewRules.dotText(waiting)
	count.Parent = d

	return b
end

function ClaimAllButton.draw(
	parent: Instance,
	order: number,
	tap: number,
	waiting: number,
	fn: () -> ()
): Frame
	local row = frame("ClaimAllRow", parent)
	row.LayoutOrder = order
	row.Size = UDim2.new(1, 0, 0, ClaimAllButton.height(tap))

	local b = button(row, tap, waiting, false)
	b.AnchorPoint = Vector2.new(0.5, 0)
	b.Position = UDim2.new(0.5, 0, 0, ClaimAllButton.ROOM)
	b.Size = UDim2.fromOffset(ClaimAllButton.WIDTH, tap)
	b.Activated:Connect(function()
		fn()
	end)
	return row
end

function ClaimAllButton.drawTop(
	parent: Instance,
	order: number,
	tap: number,
	h: number,
	waiting: number,
	fn: () -> (),
	bare: boolean?
): Frame
	local holder = frame("ClaimAllTop", parent)
	holder.LayoutOrder = order
	holder.Size = UDim2.fromOffset(
		if bare then ClaimAllButton.bareWidth(tap) else ClaimAllButton.topWidth(tap),
		h
	)
	local b = button(holder, tap, waiting, true, bare)
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromScale(0.5, 0.5)
	-- the outline draws outside the button: leave it room inside the holder
	b.Size = UDim2.new(1, -6, 0, math.min(tap, h - 6))
	b.Activated:Connect(function()
		fn()
	end)
	return holder
end

-- (indexThin, issue 4594) the look moves to a face in the middle of a clear button that is a full tap tall
function ClaimAllButton.drawThin(
	parent: Instance,
	order: number,
	tap: number,
	h: number,
	waiting: number,
	fn: () -> ()
): Frame
	local holder = ClaimAllButton.drawTop(parent, order, h, h, waiting, fn)
	local b = holder:FindFirstChild("ClaimAll") :: TextButton
	local face = frame("Face", b)
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Position = UDim2.fromScale(0.5, 0.5)
	face.Size = UDim2.new(1, 0, 0, h)
	face.BackgroundTransparency = 0
	face.BackgroundColor3 = b.BackgroundColor3
	for _, piece in b:GetChildren() do
		if piece.Name ~= "Face" then
			piece.Parent = face
		end
	end
	b.BackgroundTransparency = 1
	b.Size = UDim2.new(1, -6, 0, tap)
	return holder
end

return table.freeze(ClaimAllButton)
