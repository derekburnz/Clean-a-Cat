--!nocheck
-- BoardRead (issue 3315, switch boardRead): the readable What's new board. The board's face as UI/BoardView draws it
-- on the world screen (486 by 450 px, BoardController's paper and padding) in a plain ScreenGui at its real size
-- where the screen holds it, and the Look window with its longer words. The updates are the repo's own files, so a
-- sentence that does not fit its row shows here.
local h = ...

local GUI = "GateBoardRead"
local NOW = 1797429600 -- 2026-12-16 14:00 UTC

-- `now`: the updates with a start or an end as they stand then (issue 4928); without it they stay hidden.
-- `day` ("2026-12-30"): only the updates of that day and before it, so a newer one never pushes the scene's own down
local function updates(flagged: boolean, now: number?, day: string?)
	local BoardRules = h.UIShim.require("ReplicatedStorage.Shared.BoardRules")
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local files = Shared:FindFirstChild(BoardRules.UPDATES_FOLDER):GetChildren()
	table.sort(files, function(a, b)
		return a.Name > b.Name
	end)
	local list = {}
	for _, file in files do
		local update = require(file)
		if day == nil or update.date <= day then
			table.insert(list, update)
		end
	end
	return BoardRules.clean(BoardRules.withUpdates(
		{
			ideas = if flagged then { { icon = "Paw", name = "Pet hotel" } } else nil,
		},
		list,
		function()
			return true
		end,
		now
	))
end

local function face(board, now: number?)
	local BoardView = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BoardView")
	local camera = workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	if view.Y < 450 + 80 then
		return
	end
	h.flag("boardRead", true)
	local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = GUI
	gui.Parent = playerGui
	local paper = Instance.new("Frame")
	paper.Name = "Paper"
	paper.AnchorPoint = Vector2.new(0.5, 0.5)
	paper.Position = UDim2.fromScale(0.5, 0.5)
	paper.Size = UDim2.fromOffset(486, 450)
	paper.BackgroundColor3 = Color3.fromHex("FFFDF5")
	paper.Parent = gui
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	pad.Parent = paper
	BoardView.draw(paper, board, 8, 6, 66, now or NOW)
end

return {
	scenes = {
		{
			"BoardReadFace",
			function()
				face(updates(false))
			end,
		},
		{
			"BoardReadFaceFewRows",
			function()
				local BoardRules = h.UIShim.require("ReplicatedStorage.Shared.BoardRules")
				face(BoardRules.clean({
					news = {
						{
							icon = "ShopBuildDryer",
							name = "Blow Dryer is back",
							date = "2026-12-15",
						},
						{
							icon = "Paw",
							name = "Wwwwwwwwwwwwwwwwwwwwwwww",
							date = "2026-12-15",
							small = true,
							line = "Wwwwwwwww wwwwwwwww wwwwwwwww wwwwwwwww wwwwwwwww wwwwwwwww",
						},
					},
					ideas = { { icon = "Paw", name = "Pet hotel" } },
				}))
			end,
		},
		{
			-- a running event between two updates: its row is the tall one with the small pictures
			"BoardReadFaceEvent",
			function()
				local BoardRules = h.UIShim.require("ReplicatedStorage.Shared.BoardRules")
				face(BoardRules.clean({
					news = {
						{
							icon = "Star",
							name = "Newest update",
							date = "2026-12-15",
							line = "Wwwwwwwww wwwwwwwww wwwwwwwww wwwwwwwww wwwwwwwww wwwwwwwww",
						},
						{
							icon = "Calendar",
							name = "Winter calendar",
							date = "2026-12-14",
							last = "2026-12-24",
							line = "Open one door each day until December 24.",
							pics = { "Gift", "Coins", "Crate", "Star" },
						},
						{
							icon = "Paw",
							name = "Older update",
							date = "2026-12-13",
							line = "Wwwwwwwww wwwwwwwww wwwwwwwww wwwwwwwww wwwwwwwww wwwwwwwww",
						},
					},
				}))
			end,
		},
		{
			-- CatPass season 2's first hour (issue 4928): its row on top with its four pictures
			"BoardReadFaceSeasonTwo",
			function()
				local CatPassRules = h.UIShim.require("ReplicatedStorage.Shared.CatPassRules")
				local now = CatPassRules.SEASONS[2].startsAt + 3600
				local board = updates(false, now, "2027-01-06")
				assert(board.news[1].name == "CatPass season 2", "season 2 is not the newest update")
				face(board, now)
			end,
		},
		{
			-- the First Update's first hour (issue 5191): its row on top with its four pictures
			"BoardReadFaceFirstUpdate",
			function()
				local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
				local folder = Shared:FindFirstChild("BoardUpdates")
				local event = require(folder:FindFirstChild("2026-12-30-firstUpdate"))
				local now = event.startsAt + 3600
				local board = updates(false, now, event.date)
				assert(board.news[1].name == "First Update is here!", "First Update is not on top")
				face(board, now)
			end,
		},
		{
			"BoardReadWindow",
			function()
				-- windowFit (on in dev) keeps a tall window's X off the coin pill on the shortest phone; without
				-- it the Board window's X meets the pill there with the old tiles too
				h.hud(true)
				h.flag("windowFit", true)
				h.flag("streetBoard", true)
				h.flag("boardRead", true)
				h.UI.setBoard(updates(true))
				h.UI.open("Board")
			end,
		},
	},
	close = function()
		local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
		local gui = playerGui:FindFirstChild(GUI)
		if gui then
			gui:Destroy()
		end
		h.UI.setBoard({ news = {}, ideas = {} })
	end,
}
