--!strict
-- HotelSkipCard: "Skip the Cat Hotel wait" (switch hotelGroupSkip, issue 3371). Opened from the back door's prompt
-- while the hotel builds, on a tap only, never by itself.
--
--   HotelSkipCard.build(root)   makes the window once and returns its layer ("HotelSkip")
--   HotelSkipCard.onJoin(fn)    fn() when Join the group is pressed; the card closes
--
-- One big picture line of words (HotelSkipRules.BODY), a green Join button and a soft No thanks. UI never fires
-- remotes or opens Roblox's join prompt: ExpansionController does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local HotelSkipRules = require(Shared:WaitForChild("HotelSkipRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local ButtonPic = require(script.Parent:WaitForChild("ButtonPic"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Window = require(script.Parent:WaitForChild("Window"))

local HotelSkipCard = {}

HotelSkipCard.WINDOW = "HotelSkip"

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local SOFT_TOP, SOFT_BOTTOM = Color3.fromHex("FFF6EC"), Color3.fromHex("ECDCCA")
local MIN_TAP = 44 -- real px

local joinListeners: { () -> () } = {}

function HotelSkipCard.onJoin(fn: () -> ())
	table.insert(joinListeners, fn)
end

function HotelSkipCard.build(root: Instance): Frame
	local window = Window.new(HotelSkipCard.WINDOW, HotelSkipRules.TITLE, "Hotel", root)
	local function close()
		window.layer.Visible = false
	end
	window.close.Activated:Connect(close)

	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 20), UDim.new(0, 20)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 22), UDim.new(0, 20)
	pad.Parent = window.body
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.Padding = UDim.new(0, 14)
	stack.Parent = window.body

	local body = Instance.new("TextLabel")
	body.Name = "Body"
	body.LayoutOrder = 1
	body.BackgroundTransparency = 1
	body.Font = Kit.FONT
	body.TextColor3 = Kit.INK
	body.TextSize = 26
	body.TextWrapped = true
	body.AutomaticSize = Enum.AutomaticSize.Y
	body.Size = UDim2.fromScale(1, 0)
	body.Text = HotelSkipRules.BODY
	Kit.minText(body)
	body.Parent = window.body

	local buttons = Instance.new("Frame")
	buttons.Name = "Buttons"
	buttons.LayoutOrder = 2
	buttons.BackgroundTransparency = 1
	buttons.Size = UDim2.new(1, 0, 0, 64)
	buttons.Parent = window.body
	local later = Window.button("Later", HotelSkipRules.LATER, buttons, SOFT_TOP, SOFT_BOTTOM)
	later.TextColor3 = Kit.INK
	later.TextStrokeTransparency = 1
	later.Size = UDim2.fromScale(0.42, 1)
	later.Activated:Connect(close)
	local join = Window.button("Join", HotelSkipRules.JOIN, buttons, GREEN_TOP, GREEN_BOTTOM)
	join.AnchorPoint = Vector2.new(1, 0)
	join.Position = UDim2.fromScale(1, 0)
	join.Size = UDim2.fromScale(0.54, 1)
	join.Activated:Connect(function()
		close()
		for _, fn in joinListeners do
			task.spawn(fn)
		end
	end)

	local function redraw()
		local scale, short = Kit.screenScale()
		local width = if short then 520 else 560
		Window.fit(
			window,
			width,
			if short then 56 else 72,
			if short then 28 else 34,
			if short then 80 else 96
		)
		buttons.Size =
			UDim2.new(1, 0, 0, math.max(if short then 54 else 64, math.ceil(MIN_TAP / scale)))
		join.TextSize = if short then 21 else 24
		later.TextSize = join.TextSize
		if LiveFlags.isOn("hotelSkipPics") then
			-- (hotelSkipPics, issue 4268, off by default) friends on Join the group, the skip arrow on No thanks
			local side = ButtonPic.side(buttons.Size.Y.Offset)
			ButtonPic.set(join, "Friends", side)
			ButtonPic.set(later, "Skip", side)
		end
	end
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.layer.Visible then
			redraw()
		end
	end)
	Window.onTextSize(window.layer, redraw)
	for _, flag in { HotelSkipRules.FLAG, BuildRules.ALL_NOW_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				-- (buildInstant, issue 4734) with no build time there is no wait to skip
				if not LiveFlags.isOn(HotelSkipRules.FLAG) or BuildRules.allNow(LiveFlags.isOn) then
					close()
				end
			end)
	end
	redraw()
	return window.layer
end

return HotelSkipCard
