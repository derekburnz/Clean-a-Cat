--!nocheck
-- BoxWalk (issue 4724, switch boxWalkOpen): the opening played by the game's own OpeningController. Each scene fails
-- (a script error) on a miss.
--   BoxWalkStay  a player at the start spot opens nothing, and the arrow stays on the box
--   BoxWalkTake  the same player walks up: the server is asked to open the box; Suds then has the big arrow with "Take",
--                a tap on it takes him, and the arrow goes
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local BoxWalkRules = h.UIShim.require(SHARED .. "BoxWalkRules")
local Remotes = h.UIShim.require(SHARED .. "Remotes")
local SudsRules = h.UIShim.require(SHARED .. "SudsRules")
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

local function start()
	h.hud(true)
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
				feet.root.CFrame = CFrame.new(boxAt.X, 3, boxAt.Z + BoxWalkRules.REACH - 0.5)
				h.UIShim.advance(0.5)
				if asked("RequestOpenBox") ~= 1 then
					error(`BoxWalk: walking up asked {asked("RequestOpenBox")} times`, 0)
				end
				player:SetAttribute(SudsRules.BOX_ATTRIBUTE, false) -- the server opened it
				for _ = 1, 60 do
					h.UIShim.advance(0.05)
				end
				local arrow = pointer()
				if arrow == nil then
					error("BoxWalk: no arrow over Suds in the open box", 0)
				end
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
	},
	close = finish,
}
