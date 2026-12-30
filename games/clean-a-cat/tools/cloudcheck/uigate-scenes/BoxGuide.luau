--!nocheck
-- BoxGuide (issue 5064, switches boxGuide and boxGuideFind): the floor arrows back to the opening's closed box. The
-- scene plays the game's own Effects/OpeningScene with the real box's name and fails (a script error) on a miss.
--   BoxGuideFar   20 studs away nothing shows, 30 studs away the arrows lead to the box, within 15 they go, with the
--                 edge arrow up they wait, and they go as the box opens
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local BOX = "CleanACat_Prop_DeliveryBox"
local BoxGuide = h.UIShim.require(CLIENT .. "Controllers.BoxGuideController")
local FloorTrail = h.UIShim.require(CLIENT .. "Spa.FloorTrail")
local ArrowRoom = h.UIShim.require(CLIENT .. "UI.ArrowRoom")
local SudsRules = h.UIShim.require("ReplicatedStorage.Shared.SudsRules")
local RS = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer

local EDGE = "LiveFlag_openArrow" -- by attribute: h.flag leaves a switch the dev sizes pin on
local started = false
local edgeWas, edgeOff = nil, false
local scene, body, before, stub = nil, nil, nil, nil

local function finish()
	ArrowRoom.take("edge", false)
	if edgeOff then
		RS:SetAttribute(EDGE, edgeWas)
		edgeWas, edgeOff = nil, false
	end
	player:SetAttribute(SudsRules.BOX_ATTRIBUTE, nil)
	h.UIShim.advance(0.5)
	h.flag("boxGuide", false)
	h.flag("boxGuideFind", false)
	rawset(game, "IsLoaded", nil)
	if scene then
		scene.destroy()
		scene = nil
	end
	if body then
		player.Character = before
		body:Destroy()
		body, before = nil, nil
	end
	if stub then
		stub:Destroy()
		stub = nil
	end
end

-- The gate's tree may have no models: then a one part box with the real one's name stands in.
local function realBox()
	local assets = RS:FindFirstChild("Assets")
	if assets and assets:FindFirstChild(BOX, true) then
		return
	end
	local model = Instance.new("Model")
	model.Name = BOX
	local part = Instance.new("Part")
	part.Name = BOX .. "_Body"
	part.Size = Vector3.new(2.4, 1.8, 2.4)
	part.Parent = model
	model.PrimaryPart = part
	if assets then
		model.Parent = assets
		stub = model
	else
		stub = Instance.new("Folder")
		stub.Name = "Assets"
		model.Parent = stub
		stub.Parent = RS
	end
end

local function expectShown(want, what)
	h.UIShim.advance(1.5)
	if FloorTrail.isShown() ~= want then
		error(`BoxGuide: {what}: the floor arrows {if want then "do not show" else "show"}`, 0)
	end
end

return {
	scenes = {
		{
			"BoxGuideFar",
			function()
				h.hud(true)
				for _, name in
					{ "boxGuide", "boxGuideFind", "trailLine", "arrowClear", "arrowGate" }
				do
					h.flag(name, true)
				end
				realBox()
				h.UIShim.eventNames.MouseClick = true
				rawset(game, "IsLoaded", function()
					return true
				end)
				body = Instance.new("Model")
				local root = Instance.new("Part")
				root.Name = "HumanoidRootPart"
				root.CFrame = CFrame.new(0, 3, 30)
				root.Parent = body
				body.PrimaryPart = root
				body.Parent = workspace
				before = player.Character
				player.Character = body
				scene = h.UIShim
					.require(CLIENT .. "Effects.OpeningScene")
					.play(CFrame.new(), { shot = false })
				if scene.box.Name ~= BOX then
					error(`BoxGuide: the scene plays {scene.box.Name}, not the real box`, 0)
				end
				player:SetAttribute(SudsRules.BOX_ATTRIBUTE, true)
				if not started then
					started = true
					BoxGuide.Start()
				end
				h.UIShim.advance(0.5)
				if FloorTrail.isShown() then
					error("BoxGuide: the floor arrows show before the box has landed", 0)
				end
				for _ = 1, 120 do
					h.UIShim.advance(0.05)
				end
				root.CFrame = CFrame.new(0, 3, 10)
				expectShown(false, "10 studs away")
				root.CFrame = CFrame.new(0, 3, 20)
				expectShown(false, "20 studs away")
				root.CFrame = CFrame.new(0, 3, 30)
				expectShown(true, "30 studs away")
				local to = FloorTrail.target()
				if to == nil or Vector3.new(to.X, 0, to.Z).Magnitude > 2 then
					error("BoxGuide: the floor arrows do not lead to the box", 0)
				end
				-- the real OpenArrowController, started by ArrowClear's scenes, would write its own answer every frame
				edgeWas, edgeOff = RS:GetAttribute(EDGE), true
				RS:SetAttribute(EDGE, false)
				h.UIShim.advance(0.1)
				ArrowRoom.take("edge", true)
				expectShown(false, "with the edge arrow up")
				ArrowRoom.take("edge", false)
				expectShown(true, "the edge arrow gone again")
				root.CFrame = CFrame.new(0, 3, 12)
				expectShown(false, "back within 15 studs")
				root.CFrame = CFrame.new(0, 3, 30)
				expectShown(true, "away again")
				player:SetAttribute(SudsRules.BOX_ATTRIBUTE, false)
				expectShown(false, "the box opened")
			end,
		},
	},
	close = finish,
}
