--!strict
-- HelperPopupController: the HelperPaid remote (WorkerService, issue 743) to UI/HelperPopup, behind the switch
-- helperPopups. The server sends (id, coins) to the owner only when one of their helpers finishes a cat; this shows
-- "+coins" over that helper's stand in the player's own spa (SpaLayout's spot for the helper, a little over a
-- standing helper's head). Bad arguments are dropped. (switch popupHold, issue 2064) While a wash is on screen or just
-- ended (AskController.washHeld) the "+coins" and its sound are skipped: the coins are already paid, and nothing pops
-- over a wash.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local Audio = require(script.Parent.Parent:WaitForChild("Audio"))
local HelperPopup = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HelperPopup"))

local HelperPopupController = {}

local POP_FLAG = "helperPopFx" -- issue 801: the popup pops in with one soft coin sound
local OVER = 7 -- studs over the stand's floor spot: just over a standing helper's head

local asks: any = nil -- AskController

function HelperPopupController.Init(controllers: { [string]: any })
	asks = controllers.AskController
end

function HelperPopupController.Start()
	Remotes.event("HelperPaid").OnClientEvent:Connect(function(rawId: unknown, rawCoins: unknown)
		if not LiveFlags.isOn(WorkerRules.POPUP_FLAG) then
			return
		end
		if type(rawId) ~= "string" or type(rawCoins) ~= "number" or rawCoins ~= rawCoins then
			return
		end
		local info = WorkerRules.WORKERS[rawId]
		if info == nil or rawCoins <= 0 then
			return
		end
		if asks and asks.washHeld() then
			return
		end
		local ok, spot = pcall(SpaLayout.spot, info.spot, nil)
		if not ok then
			return
		end
		local pop = LiveFlags.isOn(POP_FLAG)
		HelperPopup.show(
			(spot :: CFrame).Position + Vector3.new(0, OVER, 0),
			math.floor(rawCoins),
			pop
		)
		if pop then
			-- the owner's one sound for this cat: AudioController skips workerDone on their own plot meanwhile
			Audio.play("coinPop")
		end
	end)
end

return HelperPopupController
