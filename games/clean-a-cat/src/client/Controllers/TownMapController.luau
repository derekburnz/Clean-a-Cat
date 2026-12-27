--!strict
-- TownMapController: the town map card and the Home button (TownMapRules, switch townMap with the ring placed, issue
-- 2047). It keeps the card's six roofs (who has each spa), dims Go and Home while a cat is carried, shows Home while
-- the player is outside their own plot (with homeFar, issue 3767: only once TownMapRules.FAR out, until back inside
-- NEAR; with homeGone, issue 4763, never), and sends TownTravel(spot) when Go or Home is pressed; the server checks the trip and moves the character.
-- Nothing opens by itself, and nothing shows before the tutorial ends (OutdoorWalkRules.ATTRIBUTE).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OutdoorWalkRules = require(Shared:WaitForChild("OutdoorWalkRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownMapRules = require(Shared:WaitForChild("TownMapRules"))

local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))

local TownMapController = {}

local CHECK_SECONDS = 0.5 -- how often the Home button looks where the player is
local BOX_SECONDS = 10 -- the own plot's box is measured again this often (builds grow it)

local player = Players.LocalPlayer
local box: { at: number, plot: Model, frame: CFrame, size: Vector3 }? = nil
local far = false -- (homeFar) the last far check, so the pill keeps showing until the player is back inside NEAR

-- Whether the map can be used now: the switch on, the ring placed and the tutorial over.
local function usable(): boolean
	return LiveFlags.isOn(TownMapRules.FLAG)
		and SpaLayout.ring()
		and player:GetAttribute(OutdoorWalkRules.ATTRIBUTE) == true
end

local function refreshSpas()
	local own = SpaLayout.slotOf(player)
	local owners: { [number]: number } = {}
	for _, other in Players:GetPlayers() do
		local slot = SpaLayout.slotOf(other)
		if slot then
			owners[slot] = other.UserId
		end
	end
	local spas = {}
	for slot = 1, SpaLayout.PLOT_COUNT do
		table.insert(spas, { slot = slot, userId = owners[slot], own = slot == own })
	end
	UI.setTownSpas(spas)
end

-- Whether the player stands outside their own plot (with a little margin); false when there is no plot to be at.
local function away(): boolean
	local slot = SpaLayout.slotOf(player)
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if slot == nil or root == nil or not root:IsA("BasePart") then
		far = false
		return false
	end
	local plot = SpaLayout.plotModel(slot)
	if plot == nil then
		far = false
		return false
	end
	local now = os.clock()
	local known = box
	if known == nil or known.plot ~= plot or now - known.at > BOX_SECONDS then
		local frame, size = plot:GetBoundingBox()
		known = { at = now, plot = plot, frame = frame, size = size }
		box = known
	end
	local measured = known :: { at: number, plot: Model, frame: CFrame, size: Vector3 }
	local offset = measured.frame:PointToObjectSpace((root :: BasePart).Position)
	if LiveFlags.isOn(TownMapRules.FAR_FLAG) then
		-- (homeFar, issue 3767) only once well away from the spa, and until back near it
		far = TownMapRules.farFromHome(TownMapRules.homeGap(offset, measured.size), far)
		return far
	end
	return TownMapRules.away(offset, measured.size)
end

-- Whether a cat keeps the player from a trip (with homeDoorCat, only one in their arms).
local function carrying(): boolean
	return TownMapRules.carried(
		player:GetAttribute(CarryRules.ATTRIBUTE),
		LiveFlags.isOn(TownMapRules.DOOR_FLAG)
	)
end

local veil: Frame? = nil
local fading = false

local function veilFrame(): Frame
	local made = veil
	if made then
		return made
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "TownTravelFade"
	gui.IgnoreGuiInset = true
	-- (issue 2275) the whole screen, under the notch too: a cover kept to the safe area leaves a bar at
	-- each side of a notch phone held sideways
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 60 -- over everything of ours
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.new(0, 0, 0)
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Active = false
	frame.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")
	veil = frame
	return frame
end

local function rootPosition(): Vector3?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then (root :: BasePart).Position else nil
end

-- Fades to black, holds until the character has moved (or the hold runs out), and fades back. A cut with Reduced Motion.
local function travelFade()
	if fading or Comfort.reducedMotion() then
		return
	end
	fading = true
	local start: Vector3? = rootPosition()
	local frame = veilFrame()
	local info = TweenInfo.new(TownMapRules.FADE_SECONDS, Enum.EasingStyle.Linear)
	TweenService:Create(frame, info, { BackgroundTransparency = 0 }):Play()
	task.delay(TownMapRules.FADE_SECONDS, function()
		local began = os.clock()
		while true do
			local here: Vector3? = rootPosition()
			local distance = 0
			if start ~= nil and here ~= nil then
				distance = ((here :: Vector3) - (start :: Vector3)).Magnitude
			end
			if TownMapRules.fadeMayLift(distance, os.clock() - began) then
				break
			end
			task.wait()
		end
		TweenService:Create(frame, info, { BackgroundTransparency = 1 }):Play()
		task.delay(TownMapRules.FADE_SECONDS, function()
			fading = false
		end)
	end)
end

function TownMapController.Init(_controllers: { [string]: any }) end

function TownMapController.Start()
	UI.onTownGo(function(spot: string)
		if usable() and not carrying() and TownMapRules.spot(spot, SpaLayout.PLOT_COUNT) then
			Remotes.event(TownMapRules.REMOTE):FireServer(spot)
			travelFade()
		end
	end)
	UI.onOpened(function(name: string)
		if name == TownMapRules.WINDOW then
			refreshSpas()
		end
	end)
	local function watch(other: Player)
		other:GetAttributeChangedSignal(SpaLayout.SLOT_ATTRIBUTE):Connect(refreshSpas)
	end
	for _, other in Players:GetPlayers() do
		watch(other)
	end
	Players.PlayerAdded:Connect(function(other: Player)
		watch(other)
		refreshSpas()
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(refreshSpas)
	end)
	player:GetAttributeChangedSignal(CarryRules.ATTRIBUTE):Connect(function()
		UI.setTownCarrying(carrying())
	end)
	UI.setTownCarrying(carrying())
	refreshSpas()
	task.spawn(function()
		while true do
			-- (issue 4005) an error here must not end the looks: the button would stay up over every menu
			local ok, problem = pcall(function()
				UI.setTownCarrying(carrying()) -- does nothing unless it changed: the switch homeDoorCat can turn any time
				-- (homeGone, issue 4763) no button any more, so nobody needs to know how far the player is
				UI.setTownHome(
					not LiveFlags.isOn(TownMapRules.GONE_FLAG) and usable() and away()
				)
				return nil :: any
			end)
			if not ok then
				warn(`[TownMap] {problem}`)
			end
			task.wait(CHECK_SECONDS)
		end
	end)
end

return TownMapController
