--!strict
-- PlayGiftController: the playtime gift ladder on this device (UI/PlayGiftLadder; PlayGiftRules, switch playGifts,
-- issue 2060). It reads the Player attributes PlayGiftService keeps (PlayGiftStart, the server time today's clock
-- read 0; PlayGiftGot, the gifts taken today) a few times a second, so the button's ring fills smoothly, and sends
-- RequestPlayGift when the card's Claim is pressed; the server checks the time and pays the next gift once.
-- The button shows only while the switch is on, the server has sent the clock, and the side buttons show (not
-- during a wash or with the More tray open). The card opens only from the button: never by itself. It closes when
-- the switch goes off or the button hides; UI.open closes it when any other window opens.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClaimAllRules = require(Shared:WaitForChild("ClaimAllRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PlayGiftRules = require(Shared:WaitForChild("PlayGiftRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local PlayGiftLadder =
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("PlayGiftLadder"))
local SideButtons =
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("SideButtons"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))

local CHECK_SECONDS = 0.25

local PlayGiftController = {}

local player = Players.LocalPlayer

local function shownNow(): boolean
	if not LiveFlags.isOn(PlayGiftRules.FLAG) then
		return false
	end
	if type(player:GetAttribute(PlayGiftRules.START_ATTRIBUTE)) ~= "number" then
		return false
	end
	-- the card's own window steps the side buttons aside (windowClear): an open card is never closed by that
	if PlayGiftLadder.isOpen() then
		return true
	end
	local side: boolean = SideButtons.any() == true
	local aside: boolean = SideButtons.isAside() == true
	local tray: boolean = SideButtons.trayOpen() == true
	return side and not aside and not tray
end

function PlayGiftController.Init(_controllers: { [string]: any }) end

function PlayGiftController.Start()
	local hud = player:WaitForChild("PlayerGui"):WaitForChild("HUD")
	local root = hud:WaitForChild("Root") :: GuiObject
	PlayGiftLadder.build(root)
	PlayGiftLadder.onClaim(function()
		if LiveFlags.isOn(PlayGiftRules.FLAG) then
			Remotes.event(PlayGiftRules.REMOTE):FireServer()
		end
	end)
	-- (claimAll, issue 2549) Claim all asks for every waiting gift; the server pays each whose time has come
	PlayGiftLadder.onClaimAll(function()
		if LiveFlags.isOn(PlayGiftRules.FLAG) and LiveFlags.isOn(ClaimAllRules.FLAG) then
			Remotes.event(ClaimAllRules.REMOTE):FireServer("playGifts")
		end
	end)
	-- the card is a UI window ("PlayGifts"): UI.open closes the others, so two never stand on each other
	PlayGiftLadder.onOpen(function()
		UI.open(PlayGiftLadder.WINDOW)
	end)
	local wasShown: boolean? = nil
	while true do
		-- (hudQuick) the quick menu's Claim shows once the server has sent today's clock
		SideButtons.setOffered(
			PlayGiftLadder.WINDOW,
			LiveFlags.isOn(PlayGiftRules.FLAG)
				and type(player:GetAttribute(PlayGiftRules.START_ATTRIBUTE)) == "number"
		)
		local shown = shownNow()
		if shown ~= wasShown then
			wasShown = shown
			PlayGiftLadder.setShown(shown)
		end
		if shown then
			local seconds = PlayGiftRules.secondsFrom(
				player:GetAttribute(PlayGiftRules.START_ATTRIBUTE),
				Workspace:GetServerTimeNow()
			) or 0
			PlayGiftLadder.set(
				seconds,
				PlayGiftRules.gotFrom(player:GetAttribute(PlayGiftRules.GOT_ATTRIBUTE))
			)
		end
		task.wait(CHECK_SECONDS)
	end
end

return PlayGiftController
