--!nocheck
-- SupporterAmounts (issue 4712, switch supporterAmounts): the Top Supporters board as the game's own
-- SupporterBoardController draws it from what the server sends: each row with its player's own character (by user id) and
-- their total with the Robux sign, and the You bar with this player's total. The controller draws on a screen part in the
-- town; its paper is copied into a plain ScreenGui at its real size, on screens tall enough to hold it. Fails when a row
-- has the cat stand-in, no total or no sign, when a total runs into its name, or when a hidden player's total shows.
local h = ...

local GUI = "GateSupporterAmounts"
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local NAMES =
	{ "Ada", "Bo", "CaptainBubblesTwenty", "Di", "Ezra", "Fen", "Gus", "Hana", "Ivo", "Juno" }
local TOTALS = { 1234567, 999999, 888888, 45210, 9999, 1240, 1240, 199, 25, 5 }

local totalRemote = nil -- the SupporterTotal remote, made here: the gate has no server to make it
local sent = nil -- the rows of the scene that is drawn, in place of JSON (the fake HttpService has none)

local function board(mine: number?, total: number, hidden: boolean)
	local UIShim = h.UIShim
	local Rules = UIShim.require("ReplicatedStorage.Shared.SupporterRules")
	local BoardScreen = UIShim.require(CLIENT .. "UI.BoardScreen")
	local Remotes = UIShim.require("ReplicatedStorage.Shared.Remotes")
	local SpaLayout = UIShim.require("ReplicatedStorage.Shared.SpaLayout")
	local RS = game:GetService("ReplicatedStorage")
	local me = game:GetService("Players").LocalPlayer
	local camera = workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	if view.Y < BoardScreen.SIZE.Y + 80 then
		return
	end
	for _, key in { "topSupporters", "boardLook", "boardTidy", "supporterAmounts" } do
		h.flag(key, true)
	end
	local rows = {}
	for i, name in NAMES do
		local id = if i == mine then me.UserId else 1000 + i
		-- places as the server gives them: equal totals share one
		local place = if i > 1 and TOTALS[i] == TOTALS[i - 1] then i - 1 else i
		table.insert(rows, { name = name, place = place, id = id, robux = TOTALS[i] })
	end
	sent = rows
	UIShim.world.internals.methods.JSONDecode = function()
		return sent
	end

	local plotsWere = workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local plots = plotsWere or Instance.new("Folder")
	plots.Name = SpaLayout.PLOTS_FOLDER
	plots.Parent = workspace
	local townWas = plots:FindFirstChild(SpaLayout.RING_NAME)
	local town = townWas or Instance.new("Folder")
	town.Name = SpaLayout.RING_NAME
	town.Parent = plots
	local stand = Instance.new("Model")
	stand.Name = Rules.MODEL_NAME
	local part = Instance.new("Part")
	part.Name = Rules.SCREEN
	part.Size = Rules.SCREEN_SIZE
	part.Parent = stand
	stand.Parent = town

	local ringWas = RS:GetAttribute(SpaLayout.RING_ATTRIBUTE)
	RS:SetAttribute(SpaLayout.RING_ATTRIBUTE, true)
	if totalRemote == nil then
		-- the folder is there only while the controller starts: Start would wait for it for ever, unseen. One that another
		-- scene left is set aside: it has no such remote, and is the one Start would look in (issue 4890).
		local other = RS:FindFirstChild(Remotes.FolderName)
		if other then
			other.Parent = nil
		end
		local folder = Instance.new("Folder")
		folder.Name = Remotes.FolderName
		totalRemote = Instance.new("RemoteEvent")
		totalRemote.Name = Rules.TOTAL_REMOTE
		totalRemote.Parent = folder
		folder.Parent = RS
		local up = false
		task.spawn(function()
			UIShim.require(CLIENT .. "Controllers.SupporterBoardController").Start()
			up = true
		end)
		folder.Parent = nil
		if other then
			other.Parent = RS
		end
		if not up then -- it waits for something: parked here, the scene would fail nothing and leave its town
			stand:Destroy()
			if townWas == nil then
				town:Destroy()
			end
			if plotsWere == nil then
				plots:Destroy()
			end
			RS:SetAttribute(SpaLayout.RING_ATTRIBUTE, ringWas)
			error("SupporterAmounts: the controller did not start")
		end
	end
	me:SetAttribute(Rules.PLACE_ATTRIBUTE, if hidden then nil else mine)
	me:SetAttribute(Rules.SUPPORTED_ATTRIBUTE, true)
	me:SetAttribute(Rules.HIDDEN_ATTRIBUTE, if hidden then true else nil)
	RS:SetAttribute(Rules.ATTRIBUTE, `rows{mine}{total}`)
	UIShim.fire(totalRemote.OnClientEvent, total)

	local playerGui = me:WaitForChild("PlayerGui")
	local drawn = playerGui:FindFirstChild("TownSupporters")
	local paper = if drawn then drawn.Paper:Clone() else nil
	-- the town goes again before anything can fail, so no other scene stands in it
	RS:SetAttribute(SpaLayout.RING_ATTRIBUTE, ringWas)
	RS:SetAttribute(Rules.ATTRIBUTE, nil)
	for _, name in { Rules.PLACE_ATTRIBUTE, Rules.SUPPORTED_ATTRIBUTE, Rules.HIDDEN_ATTRIBUTE } do
		me:SetAttribute(name, nil)
	end
	stand:Destroy()
	if townWas == nil then
		town:Destroy()
	end
	if plotsWere == nil then
		plots:Destroy() -- empty, it was the one PlotController found in VisitSpas, so no doorway was shut (issue 4890)
	end
	if paper == nil then
		error("SupporterAmounts: the controller drew no board")
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = GUI
	gui.Parent = playerGui
	paper.AnchorPoint = Vector2.new(0.5, 0.5)
	paper.Position = UDim2.fromScale(0.5, 0.5)
	paper.Size = UDim2.fromOffset(BoardScreen.SIZE.X, BoardScreen.SIZE.Y)
	paper.Parent = gui

	local wrong = {}
	local function say(text: string)
		if #wrong < 4 then
			table.insert(wrong, text)
		end
	end
	local TextService = game:GetService("TextService")
	-- a right aligned number: where its words start, with the gate's 1.2 for a real phone
	local function starts(score)
		local wide = TextService:GetTextSize(
			score.Text,
			score.TextSize,
			score.Font,
			Vector2.new(1000, 100)
		).X * 1.2
		return score.AbsolutePosition.X + score.AbsoluteSize.X - wide
	end
	for i = 1, #NAMES do
		local pill = paper.List:FindFirstChild(`Row{i}`)
		local score = if pill then pill:FindFirstChild("Score") else nil
		local sign = if pill then pill:FindFirstChild("Sign") else nil
		if not score or not sign or sign.Text ~= Rules.SIGN then
			say(`row {i} has no total or no Robux sign`)
			continue
		end
		local icon = pill.Face:FindFirstChild("Icon", true)
		if not icon or not string.find(icon.Image, `id={rows[i].id}&`, 1, true) then
			say(`row {i} does not show its player's character`)
		end
		local name = pill:FindFirstChild("Name")
		if starts(score) < name.AbsolutePosition.X + name.AbsoluteSize.X - 0.5 then
			say(`row {i}: "{score.Text}" runs into the name`)
		end
		if pill:GetAttribute("Mine") ~= (i == mine and not hidden) then
			say(`row {i}: the own row is marked wrong`)
		end
	end
	local place, footTotal = paper.Foot.Place, paper.Foot:FindFirstChild("Total")
	if hidden then
		if footTotal then
			say("the You bar shows a total while hidden")
		end
	elseif not footTotal or not paper.Foot:FindFirstChild("Sign") then
		say("the You bar has no total")
	elseif starts(footTotal) < place.AbsolutePosition.X + place.AbsoluteSize.X - 0.5 then
		say("the You bar's total runs into its words")
	end
	if #wrong > 0 then
		error(`SupporterAmounts: {table.concat(wrong, "; ")}`)
	end
end

return {
	scenes = {
		{
			"SupporterAmountsMine", -- on the board, with a long name and a long total above
			function()
				board(4, 45210, false)
			end,
		},
		{
			"SupporterAmountsBelow", -- a supporter under the ten: a thank you and their own total, no place
			function()
				board(nil, 999999, false)
			end,
		},
		{
			"SupporterAmountsHidden", -- hidden: no row and no total
			function()
				board(nil, 45210, true)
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
