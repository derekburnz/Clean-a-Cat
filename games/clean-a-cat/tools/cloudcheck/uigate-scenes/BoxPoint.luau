--!nocheck
-- BoxPoint (issue 4599, switch boxPoint): the big arrow on the opening's closed box. The scene plays the game's own
-- Effects/OpeningScene to the box's landing and fails (a script error) on a miss.
--   BoxPointOnBox   one arrow at the box, never boxArrow's small one too; big enough to tap at every size; a tap on it
--                   asks to open the box; it goes the moment the box opens
--   BoxPointOne     (issue 4642) the box just under the screen's bottom, its arrow in view: no edge arrow with it
--   BoxPointEdge    the box behind the player: the edge arrow (OpenArrowController) shows, and it goes as the box opens
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local scene = nil
local taps = 0
local body, before = nil, nil -- the stand-in player and the one it took the place of

local function gui()
	return game:GetService("Players").LocalPlayer.PlayerGui
end

local function land(at)
	h.hud(true)
	for _, name in { "boxPoint", "boxArrow", "openArrow", "arrowClear", "arrowGate" } do
		h.flag(name, true)
	end
	taps = 0
	h.UIShim.eventNames.MouseClick = true -- the box's own click; the stand-in has no such event
	rawset(game, "IsLoaded", function()
		return true
	end)
	scene = h.UIShim.require(CLIENT .. "Effects.OpeningScene").play(CFrame.new(at), {
		shot = false,
		onTap = function()
			taps += 1
		end,
	})
	for _ = 1, 120 do
		h.UIShim.advance(0.05)
	end
	if gui():FindFirstChild("CleanACat_BoxPointer") == nil then
		error("BoxPoint: the box never landed", 0)
	end
end

-- the edge arrow, led by the box as OpeningController leads it
local function edgeArrow()
	h.UIShim.setProjecting(true)
	workspace.CurrentCamera.CFrame = CFrame.new()
	workspace.CurrentCamera.FieldOfView = 70
	local controller = h.UIShim.require(CLIENT .. "Controllers.OpenArrowController")
	controller.Init({
		OpeningController = {
			leadSpot = function()
				return if scene then scene.waiting() else nil
			end,
		},
	})
	controller.Start()
	h.UIShim.advance(0.6)
	local layer = gui():FindFirstChild("CleanACat_OpenArrow")
	return layer and layer:FindFirstChild("Arrow")
end

local function finish()
	rawset(game, "IsLoaded", nil)
	h.UIShim.setProjecting(false)
	if body then
		game:GetService("Players").LocalPlayer.Character = before
		body:Destroy()
		body, before = nil, nil
	end
	if scene then
		scene.destroy()
		scene = nil
	end
end

return {
	scenes = {
		{
			"BoxPointOnBox",
			function()
				land(Vector3.new(0, 0, -12))
				local arrow = gui():FindFirstChild("CleanACat_BoxPointer")
				if arrow == nil then
					error("BoxPoint: no arrow on the landed box", 0)
				end
				if not arrow.Enabled then
					error("BoxPoint: the arrow is hidden with the box still closed", 0)
				end
				if workspace:FindFirstChild("CleanACat_BoxArrow", true) then
					error("BoxPoint: boxArrow's small arrow shows too", 0)
				end
				if arrow.Size.X.Offset < 84 then
					error(`BoxPoint: the arrow is only {arrow.Size.X.Offset} px`, 0)
				end
				-- the player stands a few steps from the box, as in the opening
				local player = game:GetService("Players").LocalPlayer
				body = Instance.new("Model")
				local root = Instance.new("Part")
				root.Name = "HumanoidRootPart"
				root.CFrame = CFrame.new(5, 3, -9)
				root.Parent = body
				body.PrimaryPart = root
				body.Parent = workspace
				before = player.Character
				player.Character = body
				h.UIShim.fire(h.UIShim.eventOf(arrow.Tap, "Activated"))
				if taps ~= 1 then
					error(`BoxPoint: a tap on the arrow asked {taps} times to open the box`, 0)
				end
				scene.open()
				if gui():FindFirstChild("CleanACat_BoxPointer") or scene.waiting() then
					error("BoxPoint: the arrow stayed after the box opened", 0)
				end
				finish()
			end,
		},
		{
			"BoxPointOne",
			function()
				-- 12 studs ahead the screen ends 8.4 under the camera: the box's base is past it, its arrow is not
				land(Vector3.new(0, -9.5, -12))
				local edge = edgeArrow()
				if edge and edge.Visible then
					error("BoxPointOne: the edge arrow shows beside the arrow on the box", 0)
				end
				finish()
			end,
		},
		{
			"BoxPointEdge",
			function()
				land(Vector3.new(12, -3, 15)) -- behind the camera, to the right
				local edge = edgeArrow()
				if not (edge and edge.Visible) then
					error("BoxPoint: no edge arrow to a box behind the player", 0)
				end
				scene.open()
				h.UIShim.advance(0.1)
				if edge.Visible then
					error("BoxPoint: the edge arrow stayed after the box opened", 0)
				end
			end,
		},
	},
	close = finish,
}
