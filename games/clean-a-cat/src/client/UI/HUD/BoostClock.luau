--!strict
-- BoostClock (issue 4748, switch groupGift; Derek 2026-12-27: "2x coins for 10 minutes would be good because then they want
-- to stay for the 10 minutes at least"): the time left of the 2x coins that a group join and the check in card's Lucky
-- Hour give, a coin and "2x 9:41" straight under the coin pill, as outlined words with no box (a HUD number). It is
-- there only while the server's clock runs (CheckinRules.LUCKY_ATTRIBUTE) and stays through a wash, where the coins are
-- earned; it steps away with the coin pill for an open window. HUD/init says where; nothing here takes a tap.
--   BoostClock.build(root, changed)        the piece, hidden; changed() when it comes or goes by its own clock
--   BoostClock.layout(scale, shown, pill)  the HUD's screen scale, whether the HUD has the spot, and the coin pill
--   BoostClock.foot()                      real px from the root's top that it reaches down to while it is on screen, else
--                                          nil: the goal card starts under it
--   BoostClock.piece()                     the piece while it is on screen, else nil
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local GroupGiftRules = require(Shared:WaitForChild("GroupGiftRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))
local TextRoom = require(script.Parent.Parent:WaitForChild("TextRoom"))

local BoostClock = {}

local EDGE = 22 -- design px from the root's right edge, as the coins
local GAP = 5 -- design px under the coin pill, its outline counted
local PILL_RIM = 4 -- design px: the pill's outline (HUD/init)
local COIN, WORDS = 24, 24 -- design px
local UNDER = 9 -- design px from the words' foot to the goal card, both outlines counted
local GREEN = Color3.fromHex("7BE85A") -- the "x2" on the 2x coins picture

local player = Players.LocalPlayer
local frame: Frame? = nil
local frameScale: UIScale? = nil
local label: TextLabel? = nil
local open = false -- the HUD has the spot
local bottom = 0 -- real px from the root's top: the coin pill's drawn bottom edge
local ticking = false
local onChange: (() -> ())? = nil

local function words(): string?
	if not LiveFlags.isOn(GroupGiftRules.FLAG) then
		return nil
	end
	return GroupGiftRules.clock(
		player:GetAttribute(CheckinRules.LUCKY_ATTRIBUTE),
		Workspace:GetServerTimeNow()
	)
end

local function draw(): boolean
	local f, l = frame, label
	if f == nil or l == nil then
		return false
	end
	local text = words()
	f.Visible = open and text ~= nil
	if text then
		l.Text = `{CheckinRules.LUCKY_TIMES}x {text}`
	end
	return text ~= nil
end

-- As draw, and tells the HUD when the piece came or went.
local function look(): boolean
	local f = frame
	local was = f ~= nil and f.Visible
	local runs = draw()
	if f and f.Visible ~= was and onChange then
		onChange()
	end
	return runs
end

-- Once a second while the clock runs, and no loop at all while it does not.
local function start()
	if not look() or ticking then
		return
	end
	ticking = true
	task.spawn(function()
		while look() do
			task.wait(1)
		end
		ticking = false
	end)
end

function BoostClock.layout(scale: number, shown: boolean, pill: GuiObject)
	local f, s = frame, frameScale
	if f == nil or s == nil then
		return
	end
	open = shown
	s.Scale = scale
	-- the pill bumps as coins land (its own scale): its height at rest is what counts
	local own = pill:FindFirstChildOfClass("UIScale") :: UIScale?
	local bump = if own and own.Scale > 0 then own.Scale / scale else 1
	if pill.AbsoluteSize.Y > 0 then
		bottom = pill.Position.Y.Offset + pill.AbsoluteSize.Y / bump
	end
	f.Position = UDim2.new(1, -EDGE, 0, math.floor(bottom + (PILL_RIM + GAP - 2) * scale + 0.5))
	draw()
end

function BoostClock.foot(): number?
	local f, s = frame, frameScale
	if f == nil or s == nil or not f.Visible then
		return nil
	end
	return f.Position.Y.Offset + (WORDS + UNDER) * s.Scale
end

function BoostClock.piece(): GuiObject?
	local f = frame
	return if f and f.Visible then f else nil
end

function BoostClock.build(root: GuiObject, changed: () -> ())
	onChange = changed
	local holder = Instance.new("Frame")
	holder.Name = "BoostClock"
	holder.AnchorPoint = Vector2.new(1, 0)
	holder.BackgroundTransparency = 1
	holder.AutomaticSize = Enum.AutomaticSize.XY
	holder.Size = UDim2.fromOffset(0, 0)
	holder.Visible = false
	local scale = Instance.new("UIScale")
	scale.Name = "HudScale"
	scale.Parent = holder
	TextRoom.hold(holder, true) -- the goal card is right under it: no room to grow with Roblox's bigger text
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Padding = UDim.new(0, 6)
	row.Parent = holder
	local coin = Instance.new("Frame")
	coin.Name = "Coin"
	coin.LayoutOrder = 1
	coin.BackgroundTransparency = 1
	coin.Size = UDim2.fromOffset(COIN, COIN)
	coin.Parent = holder
	Icons.draw("Coins", coin)
	local time = Kit.outlined("Time", holder)
	time.LayoutOrder = 2
	time.TextColor3 = GREEN
	time.TextSize = WORDS
	Kit.keepSmall(time, WORDS)
	holder.Parent = root
	frame, frameScale, label = holder, scale, time

	player:GetAttributeChangedSignal(CheckinRules.LUCKY_ATTRIBUTE):Connect(start)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. GroupGiftRules.FLAG)
		:Connect(start)
	start()
end

return BoostClock
