--!strict
-- StarterTitle (switch starterTitle, issue 5364; Derek 2026-12-30: "Add starter pack text well formatted and looking
-- good for monetization to the pack."): the Starter Pack's name as big outlined words, STARTER in white and PACK in
-- gold. Text drawn in the game, nothing to upload. On the screen's pile (HUD/StarterStack) and the Shop's big card
-- (ShopLook).
--   StarterTitle.new(parent, size, stacked)   the words from the parent's top: two lines in its middle when `stacked`,
--                                             else one line from its left
--   StarterTitle.fit(title, size)             another size, for another screen
local Kit = require(script.Parent:WaitForChild("Kit"))

local StarterTitle = {}

StarterTitle.TEXT = "STARTER PACK"
local LEAD = 0.95 -- from one line's top to the next, a share of the words' size

function StarterTitle.fit(title: Frame, size: number)
	for _, name in { "Starter", "Pack" } do
		local label = title:FindFirstChild(name) :: TextLabel
		label.TextSize = size
		Kit.keepSmall(label, size)
		if label.AnchorPoint.X > 0 then
			label.Position =
				UDim2.new(0.5, 0, 0, if name == "Pack" then math.floor(size * LEAD) else 0)
		end
	end
	local row = title:FindFirstChildOfClass("UIListLayout") :: UIListLayout?
	if row then
		row.Padding = UDim.new(0, math.floor(size * 0.28))
	end
end

function StarterTitle.new(parent: Instance, size: number, stacked: boolean): Frame
	local title = Instance.new("Frame")
	title.Name = "PackName"
	title.BackgroundTransparency = 1
	title.Size = UDim2.fromScale(1, 1)
	for order, name in { "Starter", "Pack" } do
		local label = Kit.outlined(name, title)
		label.LayoutOrder = order
		label.ZIndex = 3 + order
		label.Text = string.upper(name)
		if name == "Pack" then
			label.TextColor3 = Kit.GOLD
		end
		if stacked then
			label.AnchorPoint = Vector2.new(0.5, 0)
		end
	end
	if not stacked then
		local row = Instance.new("UIListLayout")
		row.FillDirection = Enum.FillDirection.Horizontal
		row.SortOrder = Enum.SortOrder.LayoutOrder
		row.VerticalAlignment = Enum.VerticalAlignment.Center
		row.Parent = title
	end
	StarterTitle.fit(title, size)
	title.Parent = parent
	return title
end

return table.freeze(StarterTitle)
