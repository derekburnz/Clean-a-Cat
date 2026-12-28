--!nocheck
-- SecondTake (issue 4725, switch secondTake): the big arrow of a new player's first cat comes back for their second,
-- drawn by the game's own FirstTakeController with the quest, the coins and the gift clock as the server sets them.
-- Each scene fails (a script error) on a miss.
--   SecondTakeGift   the quest is a play gift: none while one is ready, the arrow while none is; the edge arrow leads to
--                    the cat behind the player
--   SecondTakeCat    the shampoo is ready, so the quest wants a cat: the arrow and its words, big; taking the cat tells
--                    the server once, and the arrow is gone for good
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local FirstTakeRules = h.UIShim.require(SHARED .. "FirstTakeRules")
local GuideRules = h.UIShim.require(SHARED .. "GuideRules")
local LiveFlags = h.UIShim.require(SHARED .. "LiveFlags")
local PlayGiftRules = h.UIShim.require(SHARED .. "PlayGiftRules")
local Remotes = h.UIShim.require(SHARED .. "Remotes")
local Rules = h.UIShim.require(SHARED .. "SecondTakeRules")
local SupplyRules = h.UIShim.require(SHARED .. "SupplyRules")
local player = game:GetService("Players").LocalPlayer

local ON = {
	"firstPointer",
	"arrowClear",
	"arrowGate",
	"openArrow",
	"questArrow",
	"goAfford",
	"goPlayGift",
	"playGifts",
	"spaSupplies",
	"shampooGoal",
	"shampooEarly",
	"visitorGoalGone",
	"goalPath",
	"goalVariety",
	"firstTakeBig",
	Rules.FLAG,
}

local cat = nil
local feet = nil
local told = {}
local controller, edge = nil, nil
local realEvent = nil

local function placeOf(id)
	for place = GuideRules.VARIETY_BASE + 1, GuideRules.VARIETY_BASE + 40 do
		local step = GuideRules.stepNow(place, LiveFlags.isOn)
		if step and step.id == id then
			return place
		end
	end
	error(`SecondTake: no quest {id}`, 0)
end

local function part(layer, name)
	local gui = player.PlayerGui:FindFirstChild(layer)
	local found = gui and gui:FindFirstChild(name)
	return found ~= nil and found.Visible, found
end

local function start(quest)
	h.UIShim.setProjecting(true)
	h.hud(true)
	for _, name in ON do
		h.flag(name, true)
	end
	h.UI.setWashStage(nil)
	local cam = workspace.CurrentCamera
	cam.FieldOfView = 70
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 9, 12), Vector3.new(0, 4, -8))
	local model = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Parent = model
	model.Parent = workspace
	feet = { model = model, was = player.Character, root = root }
	player.Character = model
	cat = Vector3.new(0, 3.4, -16)
	root.CFrame = CFrame.new(0, 3, 4)
	told = {}
	if realEvent == nil then
		realEvent = Remotes.event
		rawset(Remotes, "event", function(name)
			return {
				FireServer = function(_, ...)
					table.insert(told, { name, ... })
				end,
			}
		end)
	end
	player:SetAttribute(GuideRules.AT_ATTRIBUTE, placeOf(quest))
	player:SetAttribute("MetSteps", "takeCat,tubCat")
	player:SetAttribute("CarryCat", "door")
	if controller == nil then
		controller = h.UIShim.require(CLIENT .. "Controllers.FirstTakeController")
		local QuestArrowRules = h.UIShim.require(SHARED .. "QuestArrowRules")
		local carry = {
			-- CarryController.takePoint: its own quest answer unless the caller has one
			takePoint = function(anyQuest)
				local wants = QuestArrowRules.wantsCat(function(name)
					return player:GetAttribute(name)
				end, LiveFlags.isOn)
				return if anyQuest or wants then cat else nil
			end,
			tubPoint = function()
				return nil
			end,
		}
		controller.Init({ CarryController = carry })
		controller.Start()
		edge = h.UIShim.require(CLIENT .. "Controllers.OpenArrowController")
		edge.Init({ CarryController = carry, FirstTakeController = controller })
		edge.Start()
	end
	h.UIShim.advance(0.6)
end

local function expectArrow(on, why)
	h.UIShim.advance(0.6)
	if part("CleanACat_FirstTake", "Arrow") ~= on then
		error(`SecondTake: {if on then "no arrow" else "an arrow"} {why}`, 0)
	end
end

local function finish()
	for _, name in { "CarryCat", "MetSteps", GuideRules.AT_ATTRIBUTE, SupplyRules.ATTRIBUTE } do
		player:SetAttribute(name, nil)
	end
	player:SetAttribute(SupplyRules.READY_ATTRIBUTE, nil)
	player:SetAttribute(PlayGiftRules.START_ATTRIBUTE, nil)
	h.flag(Rules.FLAG, false)
	h.UIShim.advance(0.2)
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

return {
	scenes = {
		{
			"SecondTakeGift",
			function()
				start("playGift")
				player:SetAttribute(PlayGiftRules.START_ATTRIBUTE, workspace:GetServerTimeNow() - 3000)
				expectArrow(false, "at a cat while a play gift is ready")
				player:SetAttribute(PlayGiftRules.START_ATTRIBUTE, workspace:GetServerTimeNow())
				expectArrow(true, "while no play gift is ready yet")
				local cam = workspace.CurrentCamera
				local was = cam.CFrame
				cam.CFrame = CFrame.lookAt(Vector3.new(0, 9, -30), Vector3.new(0, 4, -60))
				expectArrow(false, "with the cat behind the player")
				if not part("CleanACat_OpenArrow", "Arrow") then
					error("SecondTake: no edge arrow to a cat behind the player", 0)
				end
				cam.CFrame = was
				h.flag(Rules.FLAG, false)
				if not LiveFlags.isOn(Rules.FLAG) then -- dev's switch state holds it on
					expectArrow(false, "with the switch off")
				end
				finish()
			end,
		},
		{
			"SecondTakeCat",
			function()
				start("shampoo1")
				player:SetAttribute(SupplyRules.ATTRIBUTE, `{SupplyRules.SHAMPOO}:3`)
				player:SetAttribute(SupplyRules.READY_ATTRIBUTE, SupplyRules.SHAMPOO)
				expectArrow(true, "when the quest wants a cat")
				local words, _ = part("CleanACat_FirstTake", "Words")
				if not words then
					error("SecondTake: the arrow has no words", 0)
				end
				local _, arrow = part("CleanACat_FirstTake", "Arrow")
				if arrow.AbsoluteSize.X < FirstTakeRules.MIN_SIZE then
					error(`SecondTake: the arrow is {arrow.AbsoluteSize.X} px`, 0)
				end
				player:SetAttribute("CarryCat", "arms")
				h.UIShim.advance(0.2)
				if #told ~= 1 or told[1][1] ~= "RequestStepMet" or told[1][2] ~= Rules.TASK then
					error(`SecondTake: the second cat was told {#told} times`, 0)
				end
				player:SetAttribute("MetSteps", "takeCat,takeTwo,tubCat")
				player:SetAttribute("CarryCat", "door")
				expectArrow(false, "at the third cat")
				player:SetAttribute("MetSteps", "takeCat,tubCat") -- up again for the picture
				h.UIShim.advance(0.6)
			end,
		},
	},
	close = finish,
}
