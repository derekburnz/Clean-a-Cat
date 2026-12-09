--!nocheck
-- TownBoards (issue 2322, switch townBoards): a town leaderboard's face as UI/BoardScreen draws it on the board's
-- Screen (350 x 430 px): the title in words, the board's picture, one line on what it ranks, the two tabs, ten rows
-- with crowns on the top 3, and the player's own place at the foot. Drawn here in a plain ScreenGui at its real size.
-- The board stands in the world, so the gate checks it only on screens tall enough to hold it at 1:1 (desktop and the
-- tablets); a phone sees it through the camera, where a screen tap rule does not apply.
local h = ...

local GUI = "GateTownBoard"

local function board(key: string, period: string, full: boolean)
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
		table.insert(rows, { name = names[i], score = 1250000 // (i * i) })
	end
	local raw = { [key] = { [period] = rows } }
	local tops = LeaderboardRules.decodeTops(raw)
	local places =
		LeaderboardRules.decodePlaces({ [key] = { [period] = { place = 48, score = 1240 } } })
	local screen
	for _, entry in LeaderboardRules.BOARDS do
		if entry.key == key then
			screen = LeaderboardRules.screen(entry, period, tops, places)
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
		faceOf = function(name: string): string?
			return nil -- no avatars in the gate: every row shows the paw
		end,
		pickTab = function() end,
	})
end

return {
	scenes = {
		{
			"TownBoardWashers",
			function()
				board("Washers", "all", true)
			end,
		},
		{
			"TownBoardCollectorsWeek",
			function()
				board("Collectors", "week", true)
			end,
		},
		{
			"TownBoardBestSpaEmpty",
			function()
				board("BestSpa", "week", false)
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
