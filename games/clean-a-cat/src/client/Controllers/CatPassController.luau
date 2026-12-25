--!strict
-- CatPassController: the CatPass window (UI/CatPassWindow, issue 1883), behind the switch catPass. It draws the
-- window from the state CatPassService sends (the CatPass remote; nil between seasons) and sends the window's taps:
-- a reward's Claim (track and level), Claim all (one claim after another, inside the remote's limit; with claimAll
-- on one RequestClaimAll the server pays in one go) and the paid
-- track's button, which asks the server to open Roblox's prompt. The server checks every claim against the save.
-- The window never opens by itself: the HUD's CatPass button shows while a season runs (the Player attribute
-- CatPassSeason, set here) with a red "!" while a reward waits. A crate tile's chance badge opens the crate window,
-- and the CatPass comes back when that closes. (switch passWear) It also keeps what the server says the player owns
-- and has on (the PassWear remote) for the window's outfit and theme tiles, and sends a tap on one (kind and item):
-- the server checks the save owns it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local CatPassViewRules = require(Shared:WaitForChild("CatPassViewRules"))
local ClaimAllRules = require(Shared:WaitForChild("ClaimAllRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PassWearRules = require(Shared:WaitForChild("PassWearRules"))
local Products = require(Shared:WaitForChild("Products"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local WINDOW = CatPassViewRules.WINDOW
local SEASON_ATTRIBUTE = "CatPassSeason" -- Player attribute, set by this client: the HUD button waits for it
local CLAIM_GAP = 0.3 -- seconds between Claim all's claims: under the remote's 4 a second

local CatPassController = {}

local player = Players.LocalPlayer
local crates: any = nil
local state: CatPassRules.State? = nil
local claimingAll = false
local wear: PassWearRules.State? = nil -- (passWear) as the server last sent it

local function on(): boolean
	return LiveFlags.isOn(CatPassRules.FLAG)
end

local function chancesOn(): boolean
	return crates ~= nil and LiveFlags.isOn(CrateViewRules.FLAG) and LiveFlags.isOn(CrateRules.FLAG)
end

-- The paid track's price as Roblox holds it, or nil while it does not sell.
local function price(now: CatPassRules.State): number?
	local season = CatPassRules.season(now.season)
	if season == nil or not now.paidOn then
		return nil
	end
	local value = ReplicatedStorage:GetAttribute(Products.PRICE_PREFIX .. season.product)
	return if type(value) == "number" and value > 0 then value else nil
end

local function refresh()
	local now = if on() then state else nil
	local season = if now then now.season else nil
	if player:GetAttribute(SEASON_ATTRIBUTE) ~= season then
		player:SetAttribute(SEASON_ATTRIBUTE, season)
	end
	-- owned looks outlive the season: the Index lists them between seasons too (issue 4388)
	UI.setPassWear(if LiveFlags.isOn(PassWearRules.FLAG) then wear else nil)
	UI.setCatPass(now, if now then price(now) else nil, chancesOn())
	local waiting = if now then CatPassViewRules.waiting(CatPassViewRules.columns(now)) else 0
	UI.setSideAlert(WINDOW, waiting > 0)
	if now == nil and UI.isOpen(WINDOW) then
		UI.close(WINDOW)
	end
end

-- The state as the server sent it, read with care: anything that is not a state counts as none.
local function read(raw: unknown): CatPassRules.State?
	if type(raw) ~= "table" then
		return nil
	end
	local data = raw :: { [string]: any }
	if
		type(data.season) ~= "number"
		or type(data.points) ~= "number"
		or type(data.level) ~= "number"
		or type(data.inLevel) ~= "number"
		or type(data.daysLeft) ~= "number"
		or type(data.free) ~= "table"
		or type(data.paid) ~= "table"
	then
		return nil
	end
	return {
		season = data.season,
		daysLeft = data.daysLeft,
		points = data.points,
		level = data.level,
		inLevel = data.inLevel,
		free = data.free :: any,
		paid = data.paid :: any,
		owned = data.owned == true,
		paidOn = data.paidOn == true,
	}
end

function CatPassController.Init(controllers: { [string]: any })
	crates = controllers.CrateWindowController
end

function CatPassController.Start()
	Remotes.event(CatPassRules.STATE_REMOTE).OnClientEvent:Connect(function(raw: unknown)
		state = read(raw)
		refresh()
	end)
	Remotes.event(PassWearRules.STATE_REMOTE).OnClientEvent:Connect(function(raw: unknown)
		wear = if type(raw) == "table" then PassWearRules.cleanState(raw) else nil
		refresh()
	end)
	UI.onPassWear(function(kind: string, item: string)
		if on() and LiveFlags.isOn(PassWearRules.FLAG) and wear ~= nil then
			Remotes.event(PassWearRules.REMOTE):FireServer(kind, item)
		end
	end)
	UI.onCatPassClaim(function(track: string, level: number)
		if on() and state ~= nil then
			Remotes.event(CatPassRules.CLAIM_REMOTE):FireServer(track, level)
		end
	end)
	UI.onCatPassClaimAll(function()
		local now = state
		if not on() or now == nil or claimingAll then
			return
		end
		-- (claimAll, issue 2549) one ask: the server pays every waiting reward and sends one pop for all of them
		if LiveFlags.isOn(ClaimAllRules.FLAG) then
			Remotes.event(ClaimAllRules.REMOTE):FireServer("catPass")
			return
		end
		claimingAll = true
		for _, claim in CatPassViewRules.claims(CatPassViewRules.columns(now)) do
			if not on() then
				break
			end
			Remotes.event(CatPassRules.CLAIM_REMOTE):FireServer(claim.track, claim.level)
			task.wait(CLAIM_GAP)
		end
		claimingAll = false
	end)
	UI.onCatPassBuy(function()
		local now = state
		if on() and now ~= nil and CatPassViewRules.canBuy(now) then
			Remotes.event(CatPassRules.BUY_REMOTE):FireServer()
		end
	end)
	UI.onCatPassChances(function(kind: string)
		if crates and chancesOn() and crates.show(kind) then
			UI.onceClosed("Crate", function()
				-- back to the CatPass after a look at the chances
				if on() and state ~= nil and not UI.busy() then
					UI.open(WINDOW)
				end
			end)
		end
	end)
	for _, name in { CatPassRules.FLAG, CrateViewRules.FLAG, CrateRules.FLAG, PassWearRules.FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. name)
			:Connect(refresh)
	end
	for _, season in CatPassRules.SEASONS do
		ReplicatedStorage:GetAttributeChangedSignal(Products.PRICE_PREFIX .. season.product)
			:Connect(refresh)
	end
	refresh()
end

return CatPassController
