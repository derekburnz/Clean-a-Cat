--!strict
-- FirstWallController (switch firstWalls, issue 5200; FirstWallRules says when): the yellow arrow (UI/GuideArrow) from a
-- new player's wallpaper crate to the wallpaper on their walls.
--   1. A held crate whose next prize is a wallpaper: the HUD's Pets, its crates row, then Open on the Cosmetic Crate.
--   2. The wallpaper won: "Equip now" on its pop up. Missed: the HUD's Upgrade, the Spa decor tab, Walls, its tile.
--   3. It is on: these windows shut, so the walls are in sight, and one line says where more looks are.
-- A goal's arrow waits for it (ArrowHoldRules). It rests with a cat in the arms, during a wash and with hints off, and
-- each part ends after FirstWallRules.SECONDS. It opens nothing and presses nothing for the player.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArrowGateRules = require(Shared:WaitForChild("ArrowGateRules"))
local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local CosmeticsViewRules = require(Shared:WaitForChild("CosmeticsViewRules"))
local CrateShelfRules = require(Shared:WaitForChild("CrateShelfRules"))
local FirstWallRules = require(Shared:WaitForChild("FirstWallRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OpenAllRules = require(Shared:WaitForChild("OpenAllRules"))
local PatternLookRules = require(Shared:WaitForChild("PatternLookRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Client = script.Parent.Parent
local Arrow = require(Client:WaitForChild("UI"):WaitForChild("GuideArrow"))
local CrateShelf = require(Client:WaitForChild("UI"):WaitForChild("CrateShelf"))
local Hints = require(Client:WaitForChild("UI"):WaitForChild("Hints"))
local PetRoll = require(Client:WaitForChild("UI"):WaitForChild("PetRoll"))
local PetsWindow = require(Client:WaitForChild("UI"):WaitForChild("PetsWindow"))
local UI = require(Client:WaitForChild("UI"))
local WindowTabs = require(Client:WaitForChild("UI"):WaitForChild("WindowTabs"))

local FirstWallController = {}

local CHECK_SECONDS = 0.2
local PETS = "Pets"
-- What shuts once the wallpaper is on
local WINDOWS =
	{ PETS, CrateShelfRules.WINDOW, BuildViewRules.WINDOW, CosmeticsViewRules.SPA_WINDOW }

local player = Players.LocalPlayer
local mine: GuiObject? = nil -- what our arrow is on
local spent = 0 -- seconds this part's arrow has led
local won: string? = nil -- the wallpaper won and not on yet
local calmFrom = 0 -- when the roll and its pop up were last seen

local function stepId(): string?
	local step = GuideRules.stepNow(player:GetAttribute(GuideRules.AT_ATTRIBUTE), LiveFlags.isOn)
	return if step then step.id else nil
end

local function hud(window: string): GuiObject?
	local button = if UI.anyWindowOpen() then nil else UI.sideButton(window)
	return if button and button.Visible then button else nil
end

local function toCrate(): GuiObject?
	local held = CosmeticCrateRules.clean(player:GetAttribute(CosmeticCrateRules.ATTRIBUTE))
	local owned =
		CosmeticCrateRules.readOwned(player:GetAttribute(CosmeticCrateRules.OWNED_ATTRIBUTE))
	if not FirstWallRules.leads(stepId(), held, owned, spent) or PetRoll.isPlaying() then
		return nil
	end
	return CrateShelf.spot(CosmeticCrateRules.KIND) or PetsWindow.crateSpot() or hud(PETS)
end

-- The button named `name` in window `window` or on the prize pop up, while it is in sight.
local function button(root: Instance?, name: string): GuiObject?
	local found = if root then root:FindFirstChild(name, true) else nil
	return if found and found:IsA("GuiObject") and found.Visible then found :: GuiObject else nil
end

local function toWalls(id: string): GuiObject?
	local now = os.clock()
	if PetRoll.isPlaying() or UI.popShown() then
		calmFrom = now
		local playerGui = player:FindFirstChildOfClass("PlayerGui")
		return button(
			if playerGui and UI.popShown() then playerGui:FindFirstChild("RewardPopLayer") else nil,
			"EquipNow"
		)
	end
	if now - calmFrom < FirstWallRules.CALM then
		return nil
	end
	local spa = CosmeticsViewRules.SPA_WINDOW
	if UI.isOpen(spa) then
		local frame = UI.windowFrame(spa)
		local walls = CosmeticsViewRules.DECOR_PREFIX .. CosmeticsViewRules.DECOR_GROUPS[1].key
		return button(frame, `Item_{id}`) or button(frame, `Tab_{walls}`)
	elseif UI.isOpen(BuildViewRules.WINDOW) then
		return WindowTabs.button(spa)
	end
	return hud(BuildViewRules.WINDOW)
end

local function finish(id: string)
	won, spent = nil, 0
	for _, window in WINDOWS do
		UI.close(window)
	end
	UI.toast("New walls! Find more in Spa decor", "info", CosmeticCrateRules.face(id).icon)
end

local function rests(): boolean
	return not Hints.shown()
		or UI.washing()
		or player:GetAttribute(CarryRules.ATTRIBUTE) == CarryRules.ARMS
end

-- One look at the facts, `passed` seconds after the last; Start runs it five times a second, a gate scene by hand.
function FirstWallController.check(passed: number)
	local on = FirstWallRules.on()
	if not on then
		won = nil
	end
	if mine == nil and not on then
		return -- switch off: no work
	end
	local id = won
	if id and player:GetAttribute(PatternLookRules.SIGN_ATTRIBUTE) == id then
		finish(id)
		id = nil
	elseif id and spent >= FirstWallRules.SECONDS then
		won, id = nil, nil
	end
	local lit: GuiObject? = nil
	if on and not rests() then
		lit = if id then toWalls(id) else toCrate()
	end
	if lit then
		spent += passed
		Arrow.point(
			lit,
			"walls",
			ArrowGateRules.during(function(): boolean
				return not rests()
			end)
		)
	elseif mine then
		Arrow.clear("walls")
	end
	mine = lit
end

-- The crate gave wallpaper `id`: the arrow leads to putting it on.
function FirstWallController.won(id: unknown)
	if FirstWallRules.on() and FirstWallRules.isWall(id) then
		won, spent, calmFrom = id :: string, 0, os.clock()
	end
end

function FirstWallController.Init(_controllers: { [string]: any }) end

function FirstWallController.Start()
	Remotes.event(CosmeticCrateRules.OPENED).OnClientEvent:Connect(FirstWallController.won)
	Remotes.event(OpenAllRules.OPENED).OnClientEvent:Connect(function(raw: unknown)
		local haul = OpenAllRules.read(raw)
		local looks: { string } = if haul and haul.looks then haul.looks else {}
		for _, id in looks do
			FirstWallController.won(id)
		end
	end)
	task.spawn(function()
		while true do
			FirstWallController.check(task.wait(CHECK_SECONDS))
		end
	end)
end

return FirstWallController
