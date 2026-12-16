--!nocheck
-- PlayBoard (issue 3319, switch playBoard): the Top Players screen, the Playtime board as LeaderboardController draws
-- it on the Washers screen: the clock, times in place of counts ("99h 59m" is the widest), the player's own time at
-- the foot. Drawn in the clean look, and once in the cream look, at its real size on screens tall enough to hold it, as TownBoardsClean.luau does.
-- Fails when the screen is not the Playtime board's or a time runs into its row's name.
local h = ...

local GUI = "GatePlayBoard"

local function board(period: string, mine: number, clean: boolean)
	h.flag("boardLook", clean)
	h.flag("boardTidy", clean)
	h.flag("playBoard", true)
	local LeaderboardRules = h.UIShim.require("ReplicatedStorage.Shared.LeaderboardRules")
	local BoardScreen = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BoardScreen")
	local camera = workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	if view.Y < BoardScreen.SIZE.Y + 80 then
		return
	end
	local names =
		{ "Ada", "Bo", "CaptainBubblesTwenty", "Di", "Ezra", "Fen", "Gus", "Hana", "Ivo", "Juno" }
	local minutes = { 74045, 5999, 5999, 2890, 750, 600, 125, 59, 12, 1 }
	local rows = {}
	for i = 1, 10 do
		table.insert(rows, { name = names[i], score = minutes[i], id = 1000 + i })
	end
	local key = LeaderboardRules.PLAY
	local tops = LeaderboardRules.decodeTops({ [key] = { [period] = rows } })
	local places = LeaderboardRules.decodePlaces({
		[key] = { [period] = { place = mine, score = minutes[mine] } },
	})
	local shown = LeaderboardRules.shownOn(LeaderboardRules.BOARDS[1], true)
	local screen = LeaderboardRules.screen(shown, period, tops, places, 1000 + mine)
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
	BoardScreen.draw(paper, screen, {
		clean = clean,
		faceOf = function(_name: string): string?
			return nil -- the gate loads no avatars: every face shows the paw
		end,
		pickTab = function() end,
	})
	local wrong = {}
	if screen.key ~= key or screen.title ~= "Top Players" then
		table.insert(wrong, `the Washers screen shows {screen.title}`)
	end
	local TextService = game:GetService("TextService")
	for _, pill in paper.List:GetChildren() do
		local name, score = pill:FindFirstChild("Name"), pill:FindFirstChild("Score")
		if name and score and not score.TextScaled then -- the cream look steps a long time down instead
			-- the time is right aligned in its box: where its words start, with the gate's 1.2 for a real phone
			local wide = TextService:GetTextSize(
				score.Text,
				score.TextSize,
				score.Font,
				Vector2.new(1000, 100)
			).X * 1.2
			local starts = score.AbsolutePosition.X + score.AbsoluteSize.X - wide
			if starts < name.AbsolutePosition.X + name.AbsoluteSize.X - 0.5 and #wrong < 4 then
				table.insert(wrong, `{pill.Name}: "{score.Text}" runs into the name`)
			end
		end
	end
	if #wrong > 0 then
		error(`PlayBoard: {table.concat(wrong, "; ")}`)
	end
end

return {
	scenes = {
		{
			"PlayBoardAll",
			function()
				board("all", 2, true)
			end,
		},
		{
			"PlayBoardWeek",
			function()
				board("week", 9, true)
			end,
		},
		{
			"PlayBoardCream", -- the look with boardLook off
			function()
				board("all", 3, false)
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
