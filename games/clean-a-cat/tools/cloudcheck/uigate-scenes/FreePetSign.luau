--!nocheck
-- FreePetSign (issue 4054, switch freePetSign; Derek 2026-12-22: "make the free pet for joining group obvious like
-- this as it pulls lots of group joins"): the board on the free pet sign in town, as FreePetSignController draws it on
-- the stand's Screen (UI/FreePetSign from FreePetSignRules.view), at its real size of 580 x 280 px, at each step:
-- Join with a pet on the tile, Claim once joined, the playtime crate's wait, and all taken.
-- Fails (a script error) when the board's button is not the card's, the tile shows no pet with its rarity and
-- chance, a piece runs off the board, or the one tap layer is missing.
local h = ...

local GUI = "GateFreePetSign"

local function all(_key)
	return true
end

local function board(stage, group, claimed, played, playClaimed, showing, want)
	h.flag("freePetSign", true)
	local Rules = h.UIShim.require("ReplicatedStorage.Shared.FreePetSignRules")
	local ViewRules = h.UIShim.require("ReplicatedStorage.Shared.FreePetViewRules")
	local Sign = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.FreePetSign")
	local camera = workspace.CurrentCamera
	local screen = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild(GUI)
	if old then
		old:Destroy()
	end
	local view = Rules.view(
		ViewRules.gifts({
			lit = true,
			favourite = false,
			group = group,
			claimed = claimed,
			stage = stage,
			free = {
				likeAsked = false,
				likeIn = 0,
				likeClaimed = claimed,
				played = played,
				playClaimed = playClaimed,
			},
			verify = "",
			coinsPaid = claimed,
		}, all),
		showing
	)
	local wrong = {}
	if view == nil then
		error("FreePetSign: no board for the gifts")
	end
	if view.button.text ~= want.button or view.button.style ~= want.style then
		table.insert(
			wrong,
			`the button is "{view.button.text}" ({view.button.style}), not "{want.button}"`
		)
	end
	if want.pet and (view.tile.pet ~= want.pet or not view.tile.rarity or not view.tile.chance) then
		table.insert(wrong, `the tile is not {want.pet} with its rarity and chance`)
	end
	if screen.Y < Sign.SIZE.Y + 60 or screen.X < Sign.SIZE.X + 20 then
		if #wrong > 0 then
			error(`FreePetSign: {table.concat(wrong, "; ")}`)
		end
		return -- a screen smaller than the board: the rules are checked, the picture is not drawn
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = GUI
	gui.DisplayOrder = 50
	gui.Parent = playerGui
	local paper = Instance.new("Frame")
	paper.Name = "Paper"
	paper.AnchorPoint = Vector2.new(0.5, 0.5)
	paper.Position = UDim2.fromScale(0.5, 0.5)
	paper.Size = UDim2.fromOffset(Sign.SIZE.X, Sign.SIZE.Y)
	paper.Parent = gui
	Sign.draw(paper, view)
	Sign.draw(paper, view) -- a second draw changes nothing and makes nothing twice
	h.UIShim.advance(0.2)
	local taps = 0
	local at, size = paper.AbsolutePosition, paper.AbsoluteSize
	for _, d in paper:GetDescendants() do
		if d:IsA("GuiButton") then
			taps += 1
		end
		if d:IsA("GuiObject") and d.Visible and d.Name ~= "Portrait" and d.Name ~= "Image" then
			local p, s = d.AbsolutePosition, d.AbsoluteSize
			if
				p.X < at.X - 0.5
				or p.Y < at.Y - 0.5
				or p.X + s.X > at.X + size.X + 0.5
				or p.Y + s.Y > at.Y + size.Y + 0.5
			then
				if #wrong < 4 then
					table.insert(wrong, `{d:GetFullName()} runs off the board`)
				end
			end
		end
	end
	if taps ~= 1 then
		table.insert(wrong, `{taps} buttons on the board, not the one tap layer`)
	end
	local fired = 0
	Sign.onTap(paper, function()
		fired += 1
	end)
	local words = paper.Button.Words
	local note = paper.Button.Note
	if words.Visible == note.Visible then
		table.insert(wrong, "the button shows both its words and its note, or neither")
	end
	if (want.style == "join" or want.style == "claim") ~= words.Visible then
		table.insert(wrong, "a wait is drawn as a button, or a button as a wait")
	end
	if not paper.Button.Badge.Visible then
		table.insert(wrong, "the button has no picture")
	end
	if paper.Tile.Chip.Visible ~= (want.pet ~= nil) then
		table.insert(wrong, "the rarity pill does not follow the pet")
	end
	if #wrong > 0 then
		error(`FreePetSign: {table.concat(wrong, "; ")}`)
	end
end

return {
	scenes = {
		{
			"FreePetSignJoin",
			function()
				board(
					1,
					false,
					false,
					0,
					false,
					"Nebula",
					{ button = "Join", style = "join", pet = "Nebula" }
				)
			end,
		},
		{
			"FreePetSignClaim",
			function()
				board(
					1,
					true,
					false,
					0,
					false,
					"Blaze",
					{ button = "Claim", style = "claim", pet = "Blaze" }
				)
			end,
		},
		{
			"FreePetSignWait",
			function()
				board(
					2,
					true,
					true,
					720,
					false,
					"Dragon",
					{ button = "18 min to go", style = "wait" }
				)
			end,
		},
		{
			"FreePetSignDone",
			function()
				board(3, true, true, 1800, true, nil, { button = "Yours!", style = "done" })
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
