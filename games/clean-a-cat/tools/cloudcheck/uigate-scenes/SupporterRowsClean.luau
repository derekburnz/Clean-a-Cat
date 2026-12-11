--!nocheck
-- SupporterRowsClean (issue 2885, switch boardLook): the Top Supporters board's clean rows as SupporterBoardController
-- draws them with UI/BoardScreen.cleanRow: places and names only (no number, no Robux), a face or paw on each, the
-- player's own row ringed. Drawn on the dark board at its real size (350 x 430) on screens tall enough to hold it.
local h = ...

local GUI = "GateSupporterRowsClean"

return {
	scenes = {
		{
			"SupporterRowsCleanMine",
			function()
				local BoardScreen =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BoardScreen")
				local camera = workspace.CurrentCamera
				local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
				if view.Y < BoardScreen.SIZE.Y + 80 then
					return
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
				paper.BackgroundColor3 = BoardScreen.CLEAN.board
				paper.Parent = gui
				local list = Instance.new("Frame")
				list.Name = "List"
				list.BackgroundTransparency = 1
				list.Position = UDim2.fromOffset(0, 84)
				list.Size = UDim2.new(1, 0, 1, -84 - 52)
				list.Parent = paper
				local names = {
					"Ada",
					"Bo",
					"CaptainBubblesTwenty",
					"Di",
					"Ezra",
					"Fen",
					"Gus",
					"Hana",
					"Ivo",
					"Juno",
				}
				for i, name in names do
					BoardScreen.cleanRow(list, i, { place = i, name = name, mine = i == 4 })
				end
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
