--!nocheck
-- FirstTake (switch firstTakeBig): the big arrow over a new player's very first cat, with doorLead off as in live.
-- Each scene fails (a script error) on a miss.
--   FirstTakeNear  a few steps from the cat the arrow is gone and the finger shows
--   FirstTakeFar   from the tub the arrow and its words show, big, whole and off the HUD, and the finger does not; it is
--                  away with the cat still in its crate, and gone once the save has taken a cat
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local Rules = h.UIShim.require("ReplicatedStorage.Shared.FirstTakeRules")
local player = game:GetService("Players").LocalPlayer

local cat = nil -- what CarryController.takePoint answers: nil while the cat is in its crate
local feet = nil
local started = false

local function gui(name)
	return player.PlayerGui:FindFirstChild(name)
end

local function arrow()
	local layer = gui("CleanACat_FirstTake")
	return layer and layer:FindFirstChild("Arrow"), layer and layer:FindFirstChild("Words")
end

local function finger()
	local layer = gui("ShowHow")
	return layer ~= nil and layer:FindFirstChild("Finger").Visible
end

local function start()
	-- set straight: at the dev sizes h.flag keeps a pinned switch on
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_takeNoWords", false) -- these words are what it measures
	h.UIShim.setProjecting(true)
	h.hud(true)
	for _, name in
		{
			"washShowHow",
			"stepHint",
			"firstPointer",
			"hintOnCat",
			"showHand",
			"pawSmall",
			"hintClear",
			"arrowClear",
		}
	do
		h.flag(name, true)
	end
	h.flag("doorLead", false)
	h.flag(Rules.FLAG, true)
	h.UI.setWashStage(nil)
	local cam = workspace.CurrentCamera
	cam.FieldOfView = 70
	-- behind and over the player at the tub, looking at the counter
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 9, 12), Vector3.new(0, 4, -8))
	local model = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Parent = model
	model.Parent = workspace
	feet = { model = model, was = player.Character, root = root }
	player.Character = model
	player:SetAttribute("MetSteps", "")
	player:SetAttribute("CarryCat", "door")
	cat = Vector3.new(0, 3.4, -16)
	h.UI.setTask("takeCat", function()
		return cat
	end)
	if not started then
		started = true
		local controller = h.UIShim.require(CLIENT .. "Controllers.FirstTakeController")
		controller.Init({ CarryController = {
			takePoint = function()
				return cat
			end,
		} })
		controller.Start()
	end
end

local function stand(away)
	feet.root.CFrame = CFrame.new(cat.X, 3, cat.Z + away)
	h.UIShim.advance(1.5)
end

local function finish()
	h.UI.setTask(nil, nil)
	player:SetAttribute("CarryCat", nil)
	player:SetAttribute("MetSteps", nil)
	h.flag(Rules.FLAG, false)
	if feet then
		player.Character = feet.was
		feet.model:Destroy()
		feet = nil
	end
	h.UIShim.setProjecting(false)
end

return {
	scenes = {
		{
			"FirstTakeNear",
			function()
				start()
				stand(4)
				local a = arrow()
				if a and a.Visible then
					error("firstTakeBig: the big arrow shows beside the cat", 0)
				end
				if not finger() then
					error("firstTakeBig: no finger beside the cat", 0)
				end
				finish()
			end,
		},
		{
			"FirstTakeFar",
			function()
				start()
				stand(20)
				local a, words = arrow()
				if not (a and a.Visible) then
					error("firstTakeBig: no big arrow from the tub", 0)
				end
				if not words.Visible then
					error("firstTakeBig: the arrow has no words", 0)
				end
				if a.AbsoluteSize.X < Rules.MIN_SIZE then
					error(`firstTakeBig: the arrow is {a.AbsoluteSize.X} px`, 0)
				end
				if finger() then
					error("firstTakeBig: the finger shows with the big arrow", 0)
				end
				local at = cat
				cat = nil
				h.UIShim.advance(0.5)
				if a.Visible then
					error("firstTakeBig: it points at a cat in its crate", 0)
				end
				player:SetAttribute("MetSteps", "takeCat")
				cat = at
				h.UIShim.advance(0.5)
				local left = arrow()
				if left and left.Visible then
					error("firstTakeBig: it is back after the first cat", 0)
				end
				player:SetAttribute("MetSteps", "") -- up again for the picture
				h.UIShim.advance(0.6)
			end,
		},
	},
	close = finish,
}
