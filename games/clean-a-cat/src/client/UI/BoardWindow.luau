--!strict
-- BoardWindow: the street board's window (BoardRules.WINDOW, switch streetBoard, issue 1767), opened only from the
-- board's own hand prompt. The same two halves as the board (BoardView), with the older entries too: up to
-- BoardRules.WINDOW_MAX of each, in rows of four. Nothing to buy, nothing to press but Close.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoardRules = require(Shared:WaitForChild("BoardRules"))

local BoardView = require(script.Parent:WaitForChild("BoardView"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Window = require(script.Parent:WaitForChild("Window"))

local BoardWindow = {}

local SIZES = {
	full = { width = 820, band = 72, title = 34, badge = 96, pad = 20, height = 520, pic = 90 },
	short = { width = 760, band = 56, title = 30, badge = 80, pad = 12, height = 300, pic = 64 },
}
local SCREEN_MARGIN = 64
local ROOM = 30 -- the scroll bar and a little air at each side of the rows

local window: Window.Window? = nil
local scroll: ScrollingFrame? = nil
local board: BoardRules.Board = BoardRules.clean(nil)

local function redraw()
	local w, list = window, scroll
	if w == nil or list == nil or not w.layer.Visible then
		return
	end
	local scale, short = Kit.screenScale()
	local s = if short then SIZES.short else SIZES.full
	local camera = Workspace.CurrentCamera
	local screen = (if camera then camera.ViewportSize.X else 1280) / scale
	local width = math.min(Window.wide(s.width, w), screen - SCREEN_MARGIN)
	Window.fit(w, width, s.band, s.title, s.badge)
	list.Size = UDim2.new(1, 0, 0, s.height)
	local content = list:FindFirstChild("Content") :: Frame
	-- (boardRead) its rows are sized in design px: the card's width less the list's sides and scroll bar
	BoardView.draw(
		content,
		board,
		BoardRules.WINDOW_MAX,
		BoardRules.WINDOW_MAX,
		s.pic,
		os.time(),
		{ width = width - 2 * s.pad - ROOM, short = short }
	)
end

function BoardWindow.set(newBoard: BoardRules.Board)
	board = newBoard
	redraw()
end

function BoardWindow.build(root: Instance): Frame
	local w = Window.new(BoardRules.WINDOW, BoardRules.NEWS_TITLE, "Star", root)
	window = w
	w.close.Activated:Connect(function()
		w.layer.Visible = false
	end)
	w.layer:GetPropertyChangedSignal("Visible"):Connect(redraw)
	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = w.body
	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.AutomaticSize = Enum.AutomaticSize.Y
	content.Size = UDim2.new(1, -10, 0, 0)
	content.Parent = list
	scroll = list
	Window.onTextSize(w.layer, redraw)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	return w.layer
end

return BoardWindow
