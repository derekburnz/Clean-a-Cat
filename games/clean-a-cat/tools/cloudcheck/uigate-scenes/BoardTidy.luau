--!nocheck
-- BoardTidy (issue 3306, switch boardTidy, needs boardLook): the clean leaderboard's rows keep to their own pills.
-- Derek, 2026-12-16, of his own row at the top of Top Collectors: the blue highlight "shows a little bit of overlap
-- into the tab menus" and the numbers "have a little color peaking through side". Each scene draws a board with the
-- player first, in the middle or last (and the Top Supporters rows, which share the row drawing) and fails when
--   a row, its badge or its face still wears an outline drawn outside it (the ring that ran into the tabs and the
--   next row, the rims that let the fill show),
--   a badge or a face is not fully inside its pill, or the badge is not in the middle of the pill's round end,
--   an own row has no ring, or the first row comes within 3 px of a tab's outline.
-- With the switch off the same scenes fail on every row, which is the look before. Drawn in a plain ScreenGui at its
-- real size on screens tall enough to hold it at 1:1, as TownBoardsClean.luau does.
local h = ...

local GUI = "GateBoardTidy"

local function outline(piece: Instance): number
	local stroke = piece:FindFirstChildOfClass("UIStroke")
	if stroke and stroke.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then
		return stroke.Thickness
	end
	return 0
end

local function inside(piece: GuiObject, box: GuiObject): boolean
	local a, s = piece.AbsolutePosition, piece.AbsoluteSize
	local b, t = box.AbsolutePosition, box.AbsoluteSize
	return a.X >= b.X - 0.01
		and a.Y >= b.Y - 0.01
		and a.X + s.X <= b.X + t.X + 0.01
		and a.Y + s.Y <= b.Y + t.Y + 0.01
end

local function checkRows(list: Instance, paper: Instance, mine: number)
	local wrong = {}
	local function say(text: string)
		if #wrong < 4 then
			table.insert(wrong, text)
		end
	end
	local sawMine = false
	for _, pill in list:GetChildren() do
		if not (pill:IsA("Frame") and pill.Name:match("^Row%d+$")) then
			continue
		end
		local badge = pill:FindFirstChild("Badge")
		local face = pill:FindFirstChild("Face")
		if not (badge and face) then
			say(`{pill.Name} has no badge or face`)
			continue
		end
		if outline(pill) > 0 or outline(badge) > 0 or outline(face) > 0 then
			say(`{pill.Name} draws an outline outside a piece`)
		end
		if not inside(badge, pill) or not inside(face, pill) then
			say(`{pill.Name}: the badge or face leaves the pill`)
		end
		local half = pill.AbsoluteSize.Y / 2
		local middle = badge.AbsolutePosition + badge.AbsoluteSize / 2 - pill.AbsolutePosition
		if math.abs(middle.X - half) > 0.6 or math.abs(middle.Y - half) > 0.6 then
			say(`{pill.Name}: the badge is not in the middle of the pill's end`)
		end
		if pill:GetAttribute("Mine") then
			sawMine = true
			local fill = pill:FindFirstChild("Fill")
			if not fill or fill.AbsoluteSize.Y >= pill.AbsoluteSize.Y then
				say(`{pill.Name} is the player's own and has no ring`)
			end
		end
	end
	if not sawMine then
		say(`no row is marked as the player's own (place {mine})`)
	end
	local first = list:FindFirstChild("Row1")
	for _, tab in paper:GetChildren() do
		if first and tab:IsA("TextButton") and tab.Name:match("^Tab_") then
			local bottom = tab.AbsolutePosition.Y + tab.AbsoluteSize.Y + outline(tab)
			local gap = first.AbsolutePosition.Y - outline(first) - bottom
			if gap < 3 then
				say(`the first row is {gap} px from the tab {tab.Name}`)
			end
		end
	end
	if #wrong > 0 then
		error(`BoardTidy: {table.concat(wrong, "; ")}`)
	end
end

local function paperOn(BoardScreen)
	local camera = workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	if view.Y < BoardScreen.SIZE.Y + 80 then
		return nil
	end
	local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = GUI
	gui.Parent = playerGui
	local paper = Instance.new("Frame")
	paper.Name = "Paper"
	paper.AnchorPoint = Vector2.new(0.5, 0.5)
	paper.Position = UDim2.fromScale(0.5, 0.5)
	paper.Size = UDim2.fromOffset(BoardScreen.SIZE.X, BoardScreen.SIZE.Y)
	paper.Parent = gui
	return paper
end

local NAMES =
	{ "Ada", "Bo", "CaptainBubblesTwenty", "Di", "Ezra", "Fen", "Gus", "Hana", "Ivo", "Juno" }

local function board(key: string, period: string, mine: number)
	h.flag("boardLook", true)
	h.flag("boardTidy", true)
	local LeaderboardRules = h.UIShim.require("ReplicatedStorage.Shared.LeaderboardRules")
	local BoardScreen = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BoardScreen")
	local paper = paperOn(BoardScreen)
	if not paper then
		return
	end
	local rows = {}
	for i = 1, 10 do
		table.insert(rows, { name = NAMES[i], score = 1250000 // (i * i), id = 1000 + i })
	end
	local tops = LeaderboardRules.decodeTops({ [key] = { [period] = rows } })
	local places = LeaderboardRules.decodePlaces({
		[key] = { [period] = { place = mine, score = 1250000 // (mine * mine) } },
	})
	local screen
	for _, entry in LeaderboardRules.BOARDS do
		if entry.key == key then
			screen = LeaderboardRules.screen(entry, period, tops, places, 1000 + mine)
		end
	end
	BoardScreen.draw(paper, screen, {
		clean = true,
		faceOf = function(_name: string): string?
			return nil -- the gate loads no avatars: every face shows the paw
		end,
		pickTab = function() end,
	})
	checkRows(paper:FindFirstChild("List"), paper, mine)
end

return {
	scenes = {
		{
			"BoardTidyFirst", -- Derek's picture: first on Top Collectors, the ring under the tabs
			function()
				board("Collectors", "all", 1)
			end,
		},
		{
			"BoardTidyMiddle",
			function()
				board("Washers", "week", 5)
			end,
		},
		{
			"BoardTidyLast", -- two digits in the badge, the ring above the foot bar
			function()
				board("BestSpa", "all", 10)
			end,
		},
		{
			"BoardTidySupporters", -- Top Supporters' rows: no number on the right
			function()
				h.flag("boardLook", true)
				h.flag("boardTidy", true)
				local BoardScreen =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BoardScreen")
				local paper = paperOn(BoardScreen)
				if not paper then
					return
				end
				paper.BackgroundColor3 = BoardScreen.CLEAN.board
				local list = Instance.new("Frame")
				list.Name = "List"
				list.BackgroundTransparency = 1
				list.Position = UDim2.fromOffset(0, 84)
				list.Size = UDim2.new(1, 0, 1, -84 - 52)
				list.Parent = paper
				for i, name in NAMES do
					BoardScreen.cleanRow(list, i, { place = i, name = name, mine = i == 1 })
				end
				checkRows(list, paper, 1)
			end,
		},
	},
	close = function()
		local playerGui = game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui")
		local old = if playerGui then playerGui:FindFirstChild(GUI) else nil
		if old then
			old:Destroy()
		end
	end,
}
