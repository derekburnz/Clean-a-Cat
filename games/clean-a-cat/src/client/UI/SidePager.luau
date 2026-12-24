--!strict
-- SidePager (switch shelfPages, issue 4290): two gold side arrows for a row of cards that scrolls sideways, as on Catch
-- a Cat Cafe's Cafe Pass (its SidePager). They stand beside the row, never over a card. A tap glides the row on by the
-- whole cards in view (ShelfPageRules.after); an arrow with nothing more its way is grey and takes no tap. A drag still
-- scrolls the row.
--
--   SidePager.build(scroll, parent, cards, options)   the arrows at the two ends of `parent`; returns the Pager
--   pager.sees(index)      whether card `index` is whole in view
--   pager.toward(index)    the arrow that leads to card `index`, nil while it is in view
--   pager.paint()          looks at the row again (after the window shows)
--
-- Everything is read from where the cards are drawn, on screen, so it holds at every window scale: the glide moves the
-- canvas until the card stands at the row's left end, whatever a canvas px is worth on screen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ShelfPageRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShelfPageRules"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Window = require(script.Parent:WaitForChild("Window"))

local SidePager = {}

SidePager.LINE = 4 -- design px: the outline Window.button draws round an arrow

local GOLD_TOP, GOLD_BOTTOM = Color3.fromHex("FFE98A"), Color3.fromHex("FFC93C")
local GREY = Color3.fromHex("CFCFCF")
local SLACK = 0.12 -- of a card's width: a card cut by less than this still counts as whole
local SPEED = 14 -- the glide's share of the way left a second (an ease out, about 0.3 s)
local STILL_SPEED = 40 -- with Reduced Motion: there in a few frames
local LONGEST = 1.5 -- seconds at most a glide runs
local CLOSE = 0.5 -- on-screen px from its place: there

export type Options = {
	width: number, -- an arrow's size, design px
	height: number,
	page: number, -- whole cards in view
	side: number, -- design px kept clear before the first card in view
}
export type Pager = {
	sees: (index: number) -> boolean,
	toward: (index: number) -> GuiObject?,
	paint: () -> (),
}

-- The mark on an arrow: two ink bars meeting at a point, "<" or ">". Drawn, so every device shows the same one.
local function chevron(parent: Instance, way: number, wide: number): { Frame }
	local length = math.floor(wide * 0.54)
	local thick = math.max(5, math.floor(wide * 0.16))
	local bars: { Frame } = {}
	for i, up in { -1, 1 } do
		local bar = Instance.new("Frame")
		bar.Name = `Bar{i}`
		bar.BorderSizePixel = 0
		bar.BackgroundColor3 = Kit.INK
		bar.Active = false
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.new(0.5, 0, 0.5, up * math.floor((length - thick) * 0.354 + 0.5))
		bar.Size = UDim2.fromOffset(length, thick)
		bar.Rotation = -45 * up * way
		Kit.corner(bar, UDim.new(0.5, 0))
		bar.Parent = parent
		table.insert(bars, bar)
	end
	return bars
end

function SidePager.build(
	scroll: ScrollingFrame,
	parent: GuiObject,
	cards: { GuiObject },
	options: Options
): Pager
	local arrows: { [number]: { button: TextButton, face: UIGradient?, bars: { Frame } } } = {}
	local gliding: RBXScriptConnection? = nil

	local function sees(index: number): boolean
		local card: GuiObject? = cards[index]
		if card == nil then
			return false
		end
		local slack = card.AbsoluteSize.X * SLACK
		local from, to =
			scroll.AbsolutePosition.X, scroll.AbsolutePosition.X + scroll.AbsoluteSize.X
		return card.AbsolutePosition.X >= from - slack
			and card.AbsolutePosition.X + card.AbsoluteSize.X <= to + slack
	end

	-- the first whole card in view
	local function first(): number
		for index, card in cards do
			if
				card.AbsolutePosition.X
				>= scroll.AbsolutePosition.X - card.AbsoluteSize.X * SLACK
			then
				return index
			end
		end
		return #cards
	end

	local function paint()
		for way, arrow in arrows do
			local go = not sees(if way < 0 then 1 else #cards)
			if arrow.button:GetAttribute("CanGo") == go then
				continue
			end
			arrow.button:SetAttribute("CanGo", go)
			arrow.button.Active = go
			arrow.button.AutoButtonColor = go
			arrow.button.Selectable = go
			if arrow.face then
				arrow.face.Color = if go
					then ColorSequence.new(GOLD_TOP, GOLD_BOTTOM)
					else ColorSequence.new(GREY)
			end
			for _, bar in arrow.bars do
				bar.BackgroundTransparency = if go then 0 else 0.6
			end
		end
	end

	local function stop()
		local running = gliding
		if running then
			running:Disconnect()
			gliding = nil
		end
	end

	local function glide(index: number)
		stop()
		local card = cards[index]
		local speed = if Comfort.reducedMotion() then STILL_SPEED else SPEED
		local started = os.clock()
		local set: number? = nil
		gliding = RunService.RenderStepped:Connect(function(dt: number)
			local at = scroll.CanvasPosition.X
			local scale = card.AbsoluteSize.X / math.max(1, card.Size.X.Offset)
			local left = card.AbsolutePosition.X - scroll.AbsolutePosition.X - options.side * scale
			if
				math.abs(left) < CLOSE
				or os.clock() - started > LONGEST
				or scroll.Parent == nil
				or (set ~= nil and math.abs(at - set) > 1) -- the player's own drag, or the row's end
			then
				stop()
				paint()
				return
			end
			local to = math.max(0, at + left * math.min(0.5, 1 - math.exp(-speed * dt)))
			set = to
			scroll.CanvasPosition = Vector2.new(to, 0)
			paint()
		end)
	end

	for _, way in { -1, 1 } do
		local button = Window.button(
			if way < 0 then "PageLeft" else "PageRight",
			"",
			parent,
			GOLD_TOP,
			GOLD_BOTTOM
		)
		button.AnchorPoint = Vector2.new(if way < 0 then 0 else 1, 0.5)
		button.Position = UDim2.fromScale(if way < 0 then 0 else 1, 0.5)
		button.Size = UDim2.fromOffset(options.width, options.height)
		arrows[way] = {
			button = button,
			face = button:FindFirstChildOfClass("UIGradient") :: UIGradient?,
			bars = chevron(button, way, options.width),
		}
		button.Activated:Connect(function()
			if button:GetAttribute("CanGo") == true then
				glide(ShelfPageRules.after(first(), way, options.page, #cards))
			end
		end)
	end
	for _, name in { "CanvasPosition", "AbsoluteCanvasSize", "AbsoluteWindowSize" } do
		scroll:GetPropertyChangedSignal(name):Connect(paint)
	end
	-- and once the cards themselves are placed: the row's own signals can come before that
	for _, card in { cards[1], cards[#cards] } do
		card:GetPropertyChangedSignal("AbsolutePosition"):Connect(paint)
		card:GetPropertyChangedSignal("AbsoluteSize"):Connect(paint)
	end
	scroll.Destroying:Connect(stop)
	paint()

	return {
		sees = sees,
		toward = function(index: number): GuiObject?
			if index < 1 or index > #cards or sees(index) then
				return nil
			end
			return arrows[if index < first() then -1 else 1].button
		end,
		paint = paint,
	}
end

return SidePager
