--!nocheck
-- TakeNoWords (issue 5133, switch takeNoWords): the big first arrow and the finger at the counter cat have no words.
-- With them, "Take the Epic cat" jumped from side to side of the arrow, and to two lines and back, as the player walked.
-- Drawn by the game's own FirstTakeController and ShowHow. Each scene fails (a script error) on a miss.
--   TakeNoWordsNear  a few steps from the cat the finger shows, with no words
--   TakeNoWordsFar   the cat at many spots of the screen, as a walking player sees it: the arrow shows, words never do
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local EpicRules = h.UIShim.require(SHARED .. "FirstEpicRules")
local Rules = h.UIShim.require(SHARED .. "FirstTakeRules")
local player = game:GetService("Players").LocalPlayer

local cat, feet, started = nil, nil, false

local function shown(layer, name)
	local gui = player.PlayerGui:FindFirstChild(layer)
	local piece = gui and gui:FindFirstChild(name, true)
	return piece ~= nil and piece.Visible
end

local function start(away)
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
			EpicRules.FLAG,
			Rules.FLAG,
			Rules.WORDS_FLAG,
			Rules.NO_WORDS_FLAG,
		}
	do
		h.flag(name, true)
	end
	h.flag("doorLead", false)
	h.UI.setWashStage(nil)
	local cam = workspace.CurrentCamera
	cam.FieldOfView = 70
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 9, 12), Vector3.new(0, 4, -8))
	cat = Vector3.new(0, 3.4, -16)
	local model = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.CFrame = CFrame.new(cat.X, 3, cat.Z + away)
	root.Parent = model
	model.Parent = workspace
	feet = { model = model, was = player.Character }
	player.Character = model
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
	player:SetAttribute(EpicRules.ATTRIBUTE, EpicRules.KIND)
	player:SetAttribute("CarryKind", EpicRules.KIND)
	player:SetAttribute("MetSteps", "")
	player:SetAttribute("CarryCat", "door")
	h.UI.setTask("takeCat", function()
		return cat
	end)
	h.UIShim.advance(1.5)
end

local function finish()
	if feet == nil then
		return
	end
	h.UI.setTask(nil, nil)
	for _, name in { "CarryCat", "CarryKind", "MetSteps", EpicRules.ATTRIBUTE } do
		player:SetAttribute(name, nil)
	end
	h.UIShim.advance(0.2)
	player.Character = feet.was
	feet.model:Destroy()
	feet = nil
	h.UIShim.setProjecting(false)
end

return {
	scenes = {
		{
			"TakeNoWordsNear",
			function()
				start(4)
				if not shown("ShowHow", "Finger") then
					error("takeNoWords: no finger beside the cat", 0)
				end
				if shown("ShowHow", "Words") then
					error("takeNoWords: the finger has words", 0)
				end
				finish()
			end,
		},
		{
			"TakeNoWordsFar",
			function()
				start(20)
				local arrows, words = 0, 0
				for x = -21, 21, 6 do
					for y = -8, 12, 4 do
						cat = Vector3.new(x, y, -16)
						h.UIShim.advance(0.15)
						arrows += if shown("CleanACat_FirstTake", "Arrow") then 1 else 0
						words += if shown("CleanACat_FirstTake", "Words") then 1 else 0
					end
				end
				if arrows == 0 then
					error("takeNoWords: the arrow is gone too", 0)
				end
				if words > 0 then
					error(`takeNoWords: words at {words} spots; arrow at {arrows}`, 0)
				end
				cat = Vector3.new(0, 3.4, -16) -- for the picture
				h.UIShim.advance(0.6)
				if not shown("CleanACat_FirstTake", "Arrow") then
					error("takeNoWords: no arrow from the tub", 0)
				end
			end,
		},
	},
	close = finish,
}
