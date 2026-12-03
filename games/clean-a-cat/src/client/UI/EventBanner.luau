--!strict
-- EventBanner: the live events banner (switch liveEvents, issue 1399; Design's tuning section 17): a small cream
-- pill under the coin pill, one line per running effect ("2x coins for 1h 20m"). Calm words only: no red countdown
-- and no "last chance". It reads the ReplicatedStorage attributes EventService keeps and the server clock, and shows
-- only while the switch is on, an event runs and the coin pill shows.
--
--   EventBanner.build(root, above, hidden)   makes it once: it sits under the lowest piece of above() (the coin pill
--                                            and friend tag) and hides while hidden() is true
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventRules = require(Shared:WaitForChild("EventRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Kit = require(script.Parent:WaitForChild("Kit"))

local EventBanner = {}

local TEXT = 19 -- design px, the screens' floor
local PAD = Vector2.new(14, 4) -- design px inside the pill
local GAP = 6 -- real px under the piece above
local EDGE = 16 -- real px from the right edge when nothing is above
local REDRAW_SECONDS = 1
local WIDTH = 330 -- design px: the longest line ("1.5x special visitors for 71h 59m") fits at TEXT
local LINE = TEXT + 6 -- design px a line

-- The banner's lines now, from the attributes and the server clock.
local function lines(now: number): { string }
	local out: { string } = {}
	if not LiveFlags.isOn(EventRules.FLAG) then
		return out
	end
	for _, cap in EventRules.EFFECTS do
		local name = EventRules.ATTRIBUTE_PREFIX .. cap.name
		local value = ReplicatedStorage:GetAttribute(name)
		local ends = ReplicatedStorage:GetAttribute(name .. EventRules.ENDS_SUFFIX)
		if type(value) == "number" and type(ends) == "number" then
			local line = EventRules.line(cap.name, value, ends - now)
			if line then
				table.insert(out, line)
			end
		end
	end
	return out
end

function EventBanner.build(root: Frame, above: () -> { GuiObject }, hidden: () -> boolean)
	local pill = Instance.new("Frame")
	pill.Name = "EventBanner"
	pill.AnchorPoint = Vector2.new(1, 0)
	pill.BackgroundColor3 = Kit.CREAM
	pill.Visible = false
	pill.ZIndex = 4
	Kit.corner(pill, UDim.new(0, 14))
	local edge = Kit.stroke(pill, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Kit.GOLD
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, PAD.X), UDim.new(0, PAD.X)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, PAD.Y), UDim.new(0, PAD.Y)
	pad.Parent = pill
	local scale = Instance.new("UIScale")
	scale.Parent = pill
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.HorizontalAlignment = Enum.HorizontalAlignment.Right
	stack.Parent = pill
	pill.Parent = root

	local labels: { TextLabel } = {}
	local text = ""
	local function words()
		local now = lines(Workspace:GetServerTimeNow())
		text = table.concat(now, "|")
		for index = 1, math.max(#now, #labels) do
			local line = now[index]
			local label: TextLabel? = labels[index]
			if line and label == nil then
				local made = Instance.new("TextLabel")
				made.Name = `Line{index}`
				made.LayoutOrder = index
				made.BackgroundTransparency = 1
				made.Size = UDim2.fromOffset(WIDTH, LINE)
				made.Font = Kit.FONT
				made.TextColor3 = Kit.INK
				made.TextXAlignment = Enum.TextXAlignment.Right
				made.Parent = pill
				labels[index] = made
				label = made
			end
			if label then
				label.Visible = line ~= nil
				if line and label.Text ~= line then
					label.Text = line
				end
				Kit.shrinkToFit(label, TEXT)
			end
		end
		local size = UDim2.fromOffset(WIDTH + 2 * PAD.X, math.max(1, #now) * LINE + 2 * PAD.Y)
		if pill.Size ~= size then
			pill.Size = size
		end
	end
	local function draw()
		local pieces = above()
		local show = text ~= "" and #pieces > 0 and not hidden()
		if pill.Visible ~= show then
			pill.Visible = show
		end
		if not show then
			return
		end
		local s = Kit.screenScale()
		if scale.Scale ~= s then
			scale.Scale = s
		end
		local right, bottom = -math.huge, -math.huge
		for _, piece in pieces do
			right = math.max(right, piece.AbsolutePosition.X + piece.AbsoluteSize.X)
			bottom = math.max(bottom, piece.AbsolutePosition.Y + piece.AbsoluteSize.Y)
		end
		local x = if right > -math.huge
			then right - root.AbsolutePosition.X
			else root.AbsoluteSize.X - EDGE
		local y = bottom - root.AbsolutePosition.Y + GAP
		local at = UDim2.fromOffset(math.floor(x + 0.5), math.floor(y + 0.5))
		if pill.Position ~= at then
			pill.Position = at
		end
	end
	local last = -math.huge
	RunService.RenderStepped:Connect(function()
		-- the words change by the minute; the place follows the coin pill each frame (it only writes on a change)
		if os.clock() - last >= REDRAW_SECONDS then
			last = os.clock()
			words()
		end
		draw()
	end)
	local function now()
		words()
		draw()
	end
	for _, cap in EventRules.EFFECTS do
		ReplicatedStorage:GetAttributeChangedSignal(EventRules.ATTRIBUTE_PREFIX .. cap.name)
			:Connect(now)
	end
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. EventRules.FLAG)
		:Connect(now)
	now()
end

return EventBanner
