--!strict
-- ExpansionController: the prompt at the player's own back door while it is locked (ExpansionRules, issue 1041),
-- behind the switch expansionDoor. It shows "Unlock · 1500 coins" (50 on dev) until the server's Player attribute
-- ExpansionUnlocked is true; a tap asks the server (RequestUnlockExpansion), which checks the coins and the distance
-- and opens the door. Nothing opens by itself, and the prompt never says "hurry".
-- With catHotel on (HotelRules, issue 1049) the door opens through the Cat Hotel's timed build instead: the prompt
-- reads "Build the Cat Hotel · 1500 coins" (400 with spaEarly) and asks RequestBuild("CatHotel"); while it builds (the Player attribute
-- HotelBuilding) it offers Finish now (RequestFinish, with finishNow on), and it goes once the hotel is open.
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
local ExpansionRules = require(Shared:WaitForChild("ExpansionRules"))
local FinishPillRules = require(Shared:WaitForChild("FinishPillRules"))
local FinishRules = require(Shared:WaitForChild("FinishRules"))
local GiftRules = require(Shared:WaitForChild("GiftRules"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local HotelSkipRules = require(Shared:WaitForChild("HotelSkipRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

-- (switch hotelMenu, issue 1717, Derek 2026-12-04: "if someone clicks on the hotel door area maybe make it so it opens
-- it up in the build menu with it highlighted so they can see where to build it from") With it on and the Build
-- window on, the door's prompt reads "Cat Hotel · See in Build" and a tap opens the Build window with the Cat
-- Hotel's row lit in gold. The build starts from the window's own Build button, never from the door.
local MENU_FLAG = "hotelMenu"
local MENU_TEXT = "See in Build"

local function inMenu(): boolean
	return LiveFlags.isOn(MENU_FLAG) and LiveFlags.isOn(BuildViewRules.FLAG)
end

local ANCHOR_NAME = "CleanACat_BackDoorPrompt"
local ANCHOR_HEIGHT = 3 -- studs over the door's spot, about the middle of the doorway
-- (issue 1228, Sync's sweep on 04261db: "Build the Cat Hotel" was live on a brand new save with builds off on dev)
-- With it on, the door's prompt waits for the opening to end (Suds washed, with sudsWash on), and the hotel's build
-- prompt shows only while builds is on too, since the server refuses RequestBuild without it.
local GATE_FLAG = "doorGate"
local BUILDS_FLAG = "builds"

local ExpansionController = {}

local anchor: BasePart? = nil
local shown: string? = nil -- the mode the prompt was made for
local shownPrice: number? = nil -- the hotel's price it was made with

local function place(part: BasePart)
	part.CFrame = SpaLayout.spot(ExpansionRules.SPOT) * CFrame.new(0, ANCHOR_HEIGHT, 0)
end

-- What the door's prompt does now: nil (no prompt), "unlock" (expansionDoor's coin unlock), "hotel" (catHotel: start
-- the Cat Hotel's build) or "finish" (catHotel: Finish now while it builds, with finishNow on).
local function mode(): string?
	local player = Players.LocalPlayer
	if
		not LiveFlags.isOn(ExpansionRules.FLAG)
		or player:GetAttribute(ExpansionRules.ATTRIBUTE) ~= false
	then
		return nil
	end
	local gate = LiveFlags.isOn(GATE_FLAG)
	if
		gate
		and LiveFlags.isOn(SudsRules.FLAG)
		and SudsRules.cleanStage(player:GetAttribute(SudsRules.ATTRIBUTE)) < SudsRules.DONE
	then
		return nil -- the opening first: nothing at the back door before the player has met Suds
	end
	if not LiveFlags.isOn(HotelRules.FLAG) then
		return "unlock"
	end
	if gate and not LiveFlags.isOn(BUILDS_FLAG) then
		return nil -- the server takes no build with builds off, so no prompt that does nothing
	end
	if player:GetAttribute(HotelRules.BUILDING_ATTRIBUTE) == true then
		if BuildRules.allNow(LiveFlags.isOn) then
			return nil -- (buildInstant, issue 4734) the server finishes it in a moment: no wait to skip
		end
		if LiveFlags.isOn(HotelSkipRules.FLAG) then
			return "groupSkip" -- (hotelGroupSkip, issue 3371) a tap opens the card; it never opens by itself
		end
		-- (finishPill, issue 1755) Finish now is on the hotel's pill in the Build window then, not at the door
		return if LiveFlags.isOn(FinishRules.FLAG)
				and not FinishPillRules.active(LiveFlags.isOn)
			then "finish"
			else nil
	end
	return "hotel"
end

local function refresh()
	local wanted = mode()
	if wanted == "hotel" and inMenu() then
		wanted = "menu"
	end
	local hotel = BuildRules.item(HotelRules.ID, LiveFlags.isOn) :: BuildRules.Item
	if anchor and (wanted ~= shown or hotel.price ~= shownPrice) then
		(anchor :: BasePart):Destroy()
		anchor = nil
	end
	shown = wanted
	shownPrice = hotel.price
	if wanted and anchor == nil then
		local part = Instance.new("Part")
		part.Name = ANCHOR_NAME
		part.Size = Vector3.new(1, 1, 1)
		part.Transparency = 1
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		place(part)
		local made = Instance.new("ProximityPrompt")
		made.ActionText = if wanted == "menu"
			then MENU_TEXT
			elseif wanted == "hotel" then `Build the Cat Hotel · {hotel.price} coins`
			elseif wanted == "finish" then "Finish now"
			elseif wanted == "groupSkip" then HotelSkipRules.PROMPT
			else ExpansionRules.promptText(ExpansionRules.priceIn(game.GameId))
		made.ObjectText = if wanted == "unlock" then "Back door" else hotel.name
		-- (issue 3346, Derek 2026-12-16: "the see in build button for hotel takes a long delay after clicked") a prompt
		-- that only opens a window opens at a tap; the ones that spend coins keep their short hold
		made.HoldDuration = if wanted == "menu" then 0 else 0.3
		made.MaxActivationDistance = ExpansionRules.PROMPT_REACH
		made.RequiresLineOfSight = false
		made.Parent = part
		made.Triggered:Connect(function()
			if wanted == "menu" then
				UI.lightBuild("build", HotelRules.ID)
			elseif wanted == "hotel" then
				Remotes.event("RequestBuild"):FireServer(HotelRules.ID)
			elseif wanted == "finish" then
				-- (anyTwoBuilds) the slot the server says the hotel's build runs in, else its own
				local slot = Players.LocalPlayer:GetAttribute(HotelRules.BUILD_SLOT_ATTRIBUTE)
				Remotes.event("RequestFinish")
					:FireServer(if type(slot) == "string" then slot else hotel.slot)
			elseif wanted == "groupSkip" then
				UI.showHotelSkip()
			else
				Remotes.event(ExpansionRules.REMOTE):FireServer()
			end
		end)
		part.Parent = Workspace
		anchor = part
	end
end

function ExpansionController.Init(_controllers: { [string]: any }) end

function ExpansionController.Start()
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. ExpansionRules.FLAG)
		:Connect(refresh)
	Players.LocalPlayer:GetAttributeChangedSignal(ExpansionRules.ATTRIBUTE):Connect(refresh)
	-- (catHotel) the hotel's build starts or ends, or a switch the door's prompt reads changes
	Players.LocalPlayer:GetAttributeChangedSignal(HotelRules.BUILDING_ATTRIBUTE):Connect(refresh)
	-- (doorGate) the opening's stage, and the switches the gate reads
	Players.LocalPlayer:GetAttributeChangedSignal(SudsRules.ATTRIBUTE):Connect(refresh)
	for _, flag in
		{
			HotelRules.FLAG,
			FinishRules.FLAG,
			GATE_FLAG,
			BUILDS_FLAG,
			SudsRules.FLAG,
			FinishPillRules.FLAG,
			HotelSkipRules.FLAG,
			FinishPillRules.PIN_FLAG,
			MENU_FLAG,
			BuildRules.ALL_NOW_FLAG,
			"spaEarly", -- SpaTierRules.EARLY_FLAG: the hotel's price in the prompt (issue 4765)
			BuildViewRules.FLAG, -- buildWindow, which FinishPillRules.active reads too
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refresh)
	end
	-- (hotelGroupSkip) Join the group on the card: Roblox's own join prompt, then the server checks the group itself
	UI.onHotelSkipJoin(function()
		local ok, err = pcall(function()
			return GroupService:PromptJoinAsync(GiftRules.GROUP_ID)
		end)
		if not ok then
			warn(`ExpansionController: group prompt failed: {err}`)
		end
		Remotes.event(HotelSkipRules.REMOTE):FireServer()
	end)
	-- the plot placed or taken away: the prompt moves with the door
	SpaLayout.changed(function()
		local part = anchor
		if part then
			place(part)
		end
	end)
	refresh()
end

return ExpansionController
