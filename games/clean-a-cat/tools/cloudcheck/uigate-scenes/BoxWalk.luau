--!nocheck
-- BoxWalk (issue 4724, switch boxWalkOpen): the opening played by the game's own OpeningController. Each scene fails
-- (a script error) on a miss.
--   BoxWalkStay  a player at the start spot opens nothing, and the arrow stays on the box
--   BoxWalkTake  the same player walks up: the server is asked to open the box; Suds then has the big arrow with "Take",
--                a tap on it takes him, and the arrow goes
--   BoxWalkTip   (issue 4802, switch takeTipClear) at the box the tip "Take him" is hidden while the arrow is on the
--                screen, so nothing covers "Take"; with the arrow off the screen the tip shows
--   BoxTipFar    (issue 5094, switch boxTipClear) from far away the box's arrow reaches up under "Walk to the box": the tip
--                is hidden there, and shows with the arrow lower down or off the screen
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local BoxWalkRules = h.UIShim.require(SHARED .. "BoxWalkRules")
local Remotes = h.UIShim.require(SHARED .. "Remotes")
local SudsRules = h.UIShim.require(SHARED .. "SudsRules")
local TipLine = h.UIShim.require(CLIENT .. "UI.HUD.TipLine")
local TIP_CLEAR = h.UIShim.require(SHARED .. "OpeningTipRules").CLEAR_FLAG
local BOX_CLEAR = h.UIShim.require(SHARED .. "OpeningTipRules").BOX_CLEAR_FLAG
local BoxPointRules = h.UIShim.require(SHARED .. "BoxPointRules")
local player = game:GetService("Players").LocalPlayer

local AWAY = 6.2 -- studs along the floor from the start spot to the box (SpaLayout's SpotOpening and SpotBox)
local controller = nil
local feet = nil
local told = {}
local realEvent = nil
local boxAt = nil

local function asked(name)
	local count = 0
	for _, one in told do
		if one == name then
			count += 1
		end
	end
	return count
end

local function pointer()
	return player.PlayerGui:FindFirstChild("CleanACat_BoxPointer")
end

local function finish()
	h.flag(BoxWalkRules.FLAG, false)
	h.flag(TIP_CLEAR, false)
	h.flag(BOX_CLEAR, false)
	player:SetAttribute(SudsRules.BOX_ATTRIBUTE, nil)
	h.UIShim.advance(0.5)
	h.UI.setTip(nil)
	rawset(game, "IsLoaded", nil)
	if feet then
		player.Character = feet.was
		feet.model:Destroy()
		feet = nil
	end
	if realEvent then
		rawset(Remotes, "event", realEvent)
		realEvent = nil
	end
	h.UIShim.setProjecting(false)
end

local function start(tipClear)
	h.hud(true)
	h.flag(BOX_CLEAR, tipClear == true)
	for _, name in
		{ "openingBox", "sudsWash", "boxTip", "boxPoint", "arrowClear", "arrowGate", "tubNoPill" }
	do
		h.flag(name, true)
	end
	h.flag(BoxWalkRules.FLAG, true)
	h.UIShim.eventNames.MouseClick = true
	h.UIShim.setProjecting(true)
	rawset(game, "IsLoaded", function()
		return true
	end)
	told = {}
	realEvent = realEvent or Remotes.event
	rawset(Remotes, "event", function(name)
		return {
			FireServer = function()
				table.insert(told, name)
			end,
			OnClientEvent = {
				Connect = function()
					return { Disconnect = function() end }
				end,
			},
		}
	end)
	local model = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.CFrame = CFrame.new(0, 3, 0)
	root.Parent = model
	model.PrimaryPart = root
	model.Parent = workspace
	feet = { model = model, was = player.Character, root = root }
	player.Character = model
	player:SetAttribute(SudsRules.BOX_ATTRIBUTE, true)
	if controller == nil then
		controller = h.UIShim.require(CLIENT .. "Controllers.OpeningController")
		controller.Init({})
		controller.Start()
	else
		h.UIShim.advance(0.1)
	end
	for _ = 1, 130 do
		h.UIShim.advance(0.05)
	end
	local arrow = pointer()
	if arrow == nil then
		error("BoxWalk: the box never landed", 0)
	end
	boxAt = arrow.Adornee.Position
	-- the camera as a player has it, behind and over them
	feet.root.CFrame = CFrame.new(boxAt.X, 3, boxAt.Z + AWAY)
	workspace.CurrentCamera.FieldOfView = 70
	workspace.CurrentCamera.CFrame =
		CFrame.lookAt(Vector3.new(boxAt.X, 9, boxAt.Z + 16), boxAt + Vector3.new(0, 1, 0))
	table.clear(told)
	h.UIShim.advance(3)
end

-- The player walks up, the server opens the box, and Suds is up in it.
local function walkUp()
	feet.root.CFrame = CFrame.new(boxAt.X, 3, boxAt.Z + BoxWalkRules.REACH - 0.5)
	h.UIShim.advance(0.5)
	if asked("RequestOpenBox") ~= 1 then
		error(`BoxWalk: walking up asked {asked("RequestOpenBox")} times`, 0)
	end
	player:SetAttribute(SudsRules.BOX_ATTRIBUTE, false) -- the server opened it
	for _ = 1, 60 do
		h.UIShim.advance(0.05)
	end
	if pointer() == nil then
		error("BoxWalk: no arrow over Suds in the open box", 0)
	end
end

return {
	scenes = {
		{
			"BoxWalkStay",
			function()
				start()
				if asked("RequestOpenBox") ~= 0 then
					error("BoxWalk: the box opens for a player who stands still", 0)
				end
				if pointer() == nil then
					error("BoxWalk: no arrow on the closed box", 0)
				end
				finish()
			end,
		},
		{
			"BoxWalkTake",
			function()
				start()
				walkUp()
				local arrow = pointer()
				if arrow.Tap.Say.Text ~= BoxWalkRules.TAKE then
					error("BoxWalk: the arrow does not say Take", 0)
				end
				if arrow.Tap.IconBox.AbsoluteSize.X < 84 then
					error(`BoxWalk: the arrow is {arrow.Tap.IconBox.AbsoluteSize.X} px`, 0)
				end
				h.UIShim.fire(h.UIShim.eventOf(arrow.Tap, "Activated"))
				h.UIShim.advance(0.1)
				if pointer() then
					error("BoxWalk: the arrow stayed after a tap on Take", 0)
				end
			end,
		},
		{
			"BoxWalkTip",
			function()
				start()
				h.flag(TIP_CLEAR, true)
				h.flag(TipLine.FLAG, true)
				walkUp()
				local pill = TipLine.shown()
				if pill == nil then
					error("BoxWalk: no tip while Suds waits in the box", 0)
				end
				local camera = workspace.CurrentCamera
				local toward = camera.CFrame
				camera.CFrame = toward * CFrame.Angles(0, math.pi, 0)
				h.UIShim.advance(0.1)
				if not pill.Visible then
					error("BoxWalk: the arrow is off the screen and no tip says what to do", 0)
				end
				camera.CFrame = toward
				h.UIShim.advance(0.1)
				if pill.Visible then
					error('BoxWalk: the tip "Take him" shows over the arrow that says Take', 0)
				end
			end,
		},
		{
			"BoxTipFar",
			function()
				h.flag(TipLine.FLAG, true)
				start(true)
				local pill = TipLine.shown()
				if pill == nil then
					error("BoxTipFar: no tip while the box waits closed", 0)
				end
				local camera = workspace.CurrentCamera
				local inset = game:GetService("GuiService"):GetGuiInset().Y
				local bottom = pill.AbsolutePosition.Y + inset + pill.AbsoluteSize.Y
				local px = pointer().Size.Y.Offset
				local tip = boxAt + Vector3.new(0, 2, 0)
				-- from 40 studs away, the camera tipped down until the arrow's tip stands `y` px down the screen
				local function look(y)
					local from = CFrame.new(boxAt.X, 14, boxAt.Z + 40)
					for turn = -60, 60, 0.25 do
						camera.CFrame = from * CFrame.Angles(math.rad(-turn), 0, 0)
						local at = camera:WorldToViewportPoint(tip)
						if at.Z > 0 and at.Y <= y then
							h.UIShim.advance(0.2)
							return
						end
					end
					error("BoxTipFar: no such view", 0)
				end
				look(bottom + px / 2)
				if pill.Visible then
					error("BoxTipFar: the tip covers the top of the box's arrow", 0)
				end
				look(bottom + px + BoxPointRules.KEEP + 40)
				if not pill.Visible then
					error("BoxTipFar: the tip is hidden with the arrow clear of it", 0)
				end
				look(bottom + px / 2)
				camera.CFrame *= CFrame.Angles(0, math.pi, 0)
				h.UIShim.advance(0.2)
				if not pill.Visible then
					error("BoxTipFar: the arrow is off the screen and no tip shows", 0)
				end
				look(bottom + px / 2)
			end,
		},
	},
	close = finish,
}
