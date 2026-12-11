--!nocheck
-- TownBoardsClean (issue 2883, switch boardLook): the town leaderboard's clean Catch a Cat Cafe look as UI/BoardScreen
-- draws it with opts.clean: the dark board, cream row pills, medal badges for 1 to 3, a face on every row, the
-- player's own row ringed in sky blue and the "You: #N" bar at the foot. Drawn in a plain ScreenGui at its real size,
-- on screens tall enough to hold it at 1:1 (desktop and the tablets), as TownBoards.luau does for the old look.
local h = ...

local GUI = "GateTownBoardClean"

local function board(key: string, period: string, full: boolean, mine: number?)
	local LeaderboardRules = h.UIShim.require("ReplicatedStorage.Shared.LeaderboardRules")
	local BoardScreen = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BoardScreen")
	local camera = workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	if view.Y < BoardScreen.SIZE.Y + 80 then
		return
	end
	local names =
		{ "Ada", "Bo", "CaptainBubblesTwenty", "Di", "Ezra", "Fen", "Gus", "Hana", "Ivo", "Juno" }
	local rows = {}
	for i = 1, if full then 10 else 0 do
		table.insert(rows, { name = names[i], score = 1250000 // (i * i), id = 1000 + i })
	end
	local raw = { [key] = { [period] = rows } }
	local tops = LeaderboardRules.decodeTops(raw)
	local own = if mine
		then { place = mine, score = 1250000 // (mine * mine) }
		else { place = 48, score = 1240 }
	local places = LeaderboardRules.decodePlaces({ [key] = { [period] = own } })
	local screen
	for _, entry in LeaderboardRules.BOARDS do
		if entry.key == key then
			screen = LeaderboardRules.screen(
				entry,
				period,
				tops,
				places,
				if mine then 1000 + mine else nil
			)
		end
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
	BoardScreen.draw(paper, screen, {
		clean = true,
		faceOf = function(_name: string): string?
			return nil -- the gate loads no avatars: every face shows the paw
		end,
		pickTab = function() end,
	})
end

return {
	scenes = {
		{
			"TownBoardCleanMine",
			function()
				board("Washers", "all", true, 3)
			end,
		},
		{
			"TownBoardCleanNotOn",
			function()
				board("Collectors", "week", true, nil)
			end,
		},
		{
			"TownBoardCleanEmpty",
			function()
				board("BestSpa", "week", false, nil)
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
