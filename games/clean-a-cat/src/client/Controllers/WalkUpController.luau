--!strict
-- WalkUpController: the one walk-up ring for every town stand (WalkUpRules; issue 2335 for the Codes stand, issue 2320
-- for the rest; the walk-up rule of docs/design/clean-a-cat/features/cat-cafe-stations.md section 2, from Cat Cafe)
-- and the stands' red "!" (UI/ReadyBang, issue 2339). One entry in STATIONS per stand:
--   Codes        (codesWalkUp with codeStall) the street's and the town's Codes stand open the Shop on Featured with
--                the Codes tab glowing, so the store is seen first
--   Advent       (advent with christmasEvent) the advent board opens the advent card; "!" while today's door waits
--   Stall        (walkUpStands with townStall) the Travelling Stall's keeper opens the stall card (issue 2320)
--   Feedback     (walkUpStands with feedbackMailbox and feedbackWalkUp, issue 2418) the mailbox opens the Send
--                feedback card; a keyboard player gets the cursor only after standing still (FeedbackStandController)
--   EventBooth   (walkUpStands with christmasEvent) the booth opens the Event Booth window; "!" while its gift or a
--                present waits
--   Group        (walkUpStands with groupStand, issue 2341) the group reward stand opens the Gift card until the gift
--                is claimed; "!" while the gift is lit and not claimed
--   Expedition   (expeditionRing with expeditionDesk, issue 3720) the Cat Hotel's Expedition check-in on the player's
--                own plot opens the Expeditions window from its mint half ring (Derek 2026-12-21: "expeditions menu
--                should auto open when on the stand area"); its "!" stays ExpeditionDeskController's, shown inside
--                the spa too
-- With walkUpStands on, every stand gets the same drawn ring (StandRing: RADIUS, in front of the stand, its colour and
-- picture; a ring built into the model is hidden), fitted inside the server's reach (WalkUpRules.fit) and kept apart
-- from its neighbours (WalkUpRules.apart); with stationLayout on (issue 2567) a town stand's ring is centred on it and
-- circles it (TownPropRules.ringRadius), its picture lying between the stand's front and the rim. With ringFront on too (issue 3527) the ring lies in front of the stand instead (TownPropRules.frontOffset, FRONT_RADIUS), its picture in the middle. Off, the Codes stand keeps its model's small ring and the advent board its
-- gold ring, as they shipped.
-- The rule: walking onto a ring opens its window, walking off closes a window the ring opened (with ringKeepsOwn, issue
-- 3113, only while that same opening is still up: once shut by hand, a window opened again by hand stays open). Once a visit, only while
-- calm (no window, recap or dim step up, no wash, no cat carried, the first session's tutorial over; with ringDoorCat,
-- issue 3309, a cat still waiting at the door with its customer is not carried: off, it held every ring shut); a window closed
-- by hand stays shut until the player walks away and back; a player who spawns inside a ring is not served until they
-- step out and in; the stands behind walkUpStands open nothing in a session's first SETTLE_SECONDS; where two rings
-- still touch only the nearer opens. While a stand's ring stands, its hand prompt is off (the ring is the way in); it
-- comes back when the ring is gone, so a stand always has a way in. Derek's own exception to "no menu opens by itself"
-- (2026-12-08), for town stands with a drawn ring. Measures on this client only and fires nothing: every window keeps
-- its own server checks (the stall's buy its 20 stud reach).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdventBoardRules = require(Shared:WaitForChild("AdventBoardRules"))
local AdventRules = require(Shared:WaitForChild("AdventRules"))
local ExpeditionDeskRules = require(Shared:WaitForChild("ExpeditionDeskRules"))
local ExpeditionViewRules = require(Shared:WaitForChild("ExpeditionViewRules"))
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local FeedbackRules = require(Shared:WaitForChild("FeedbackRules"))
local GiftRules = require(Shared:WaitForChild("GiftRules"))
local GiftViewRules = require(Shared:WaitForChild("GiftViewRules"))
local GroupStandRules = require(Shared:WaitForChild("GroupStandRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OutdoorWalkRules = require(Shared:WaitForChild("OutdoorWalkRules"))
local ReadyBangViewRules = require(Shared:WaitForChild("ReadyBangViewRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local StoreTabRules = require(Shared:WaitForChild("StoreTabRules"))
local StreetDressRules = require(Shared:WaitForChild("StreetDressRules"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))
local TownStallRules = require(Shared:WaitForChild("TownStallRules"))
local WalkUpRules = require(Shared:WaitForChild("WalkUpRules"))

local OwnRoof = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("OwnRoof"))
local ReadyBang = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("ReadyBang"))
local StandRing = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("StandRing"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))

local WalkUpController = {}

local SLOW_EVERY = 10 -- looks between passes that find the stands, draw rings and "!" and switch prompts (1 s)
local ANCHORS = { "PromptAnchor", "Prompt" } -- the stand's front attachments a drawn ring sits in front of
local GOLD = Color3.fromHex("FFC94D")
local OWN_FLAG = "ringKeepsOwn" -- issue 3113: walking off closes only a window the ring itself still holds open

type Station = {
	name: string,
	town: string?, -- its station on the square (TownPropRules) when not `name`: the group stand is "Gift"
	on: () -> boolean, -- its walk-up switches and the stand's own
	drawn: () -> boolean, -- uses the drawn ring (else the model's own `ring` part)
	models: () -> { Model }, -- every copy standing now
	ring: string?, -- the name ending of the model's own ring part (its middle), while not drawn
	own: ((model: Model) -> (Vector3?, number?))?, -- (issue 3720) the ring's middle and radius, measured by the station
	ownBang: boolean?, -- its "!" is hung by its own controller: the slow pass leaves it alone
	colour: Color3,
	icon: string, -- the drawn ring's picture (Icons)
	reach: number?, -- studs from the stand's spot the server takes its window's actions
	settle: boolean?, -- opens nothing in a session's first SETTLE_SECONDS
	prompt: string?, -- the stand's hand prompt, off while its ring stands
	window: string,
	opens: (() -> boolean)?, -- a step in opens the window now (nil: always); false counts the visit as served
	open: () -> (),
	bang: (() -> boolean)?, -- a real reward waits there for this player
}

-- One copy of a stand as measured on the last slow pass.
type Spot = { station: Station, model: Model, x: number, z: number, radius: number }

local player = Players.LocalPlayer
local controllers: { [string]: any } = {}
local spots: { Spot } = {}
local states: { [string]: WalkUpRules.State } = {}
local opened: { [string]: boolean } = {} -- the ring opened this station's window on this visit
local looks = 0

local function walkUpOn(): boolean
	return LiveFlags.isOn(WalkUpRules.FLAG) and SpaLayout.ring()
end

local function townStand(name: string): Model?
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if plots then plots:FindFirstChild(SpaLayout.RING_NAME) else nil
	local stations = if town then town:FindFirstChild(TownPropRules.FOLDER) else nil
	local found = if stations
		then stations:FindFirstChild(TownPropRules.NAME_PREFIX .. name)
		else nil
	return if found and found:IsA("Model") then found :: Model else nil
end

local function oneStand(name: string): () -> { Model }
	return function()
		local model = townStand(name)
		return if model then { model } else {}
	end
end

local function adventView(): any
	local advent = controllers.AdventController
	return if advent then advent.view() else nil
end

local STATIONS: { Station } = {
	{
		-- (codesWalkUp, issue 2335) Derek: "have it open into the store so that people have to see the store first ...
		-- but should be able to see the Codes tab on the left side"
		name = "Codes",
		on = function()
			return LiveFlags.isOn("codesWalkUp") and StreetDressRules.stallOn(LiveFlags.isOn)
		end,
		drawn = walkUpOn,
		models = function()
			local out: { Model } = {}
			local street = Workspace:FindFirstChild(StreetDressRules.FOLDER)
			local stall = if street then street:FindFirstChild("Stall") else nil
			if stall and stall:IsA("Model") then
				table.insert(out, stall :: Model)
			end
			local town = townStand("Codes")
			if town then
				table.insert(out, town)
			end
			return out
		end,
		ring = "_CodesCircle", -- Model-Agent's codes_stand.py
		colour = Color3.fromHex("FF6B5E"),
		icon = "TownPinCodes",
		prompt = "CodesPrompt", -- StreetDressController's
		window = "Shop",
		open = function()
			UI.open("Shop")
			local codesTab = LiveFlags.isOn(StoreTabRules.CODES_FLAG)
			-- (codesTabFirst, issue 3061) straight onto the Codes tab, no nudge; off keeps Featured first
			if codesTab and LiveFlags.isOn("codesTabFirst") then
				UI.showShopTab("Codes")
				return
			end
			UI.showShopTab(StoreTabRules.FIRST)
			if codesTab then
				UI.nudgeShopTab("Codes")
			end
		end,
	},
	{
		-- (advent, issue 2376) the board's gold ring, moved here from AdventBoardController so there is one ring rule
		name = "Advent",
		on = function()
			local view = adventView()
			return view ~= nil and view.offered == true
		end,
		drawn = function()
			return true
		end,
		models = oneStand(AdventBoardRules.STATION),
		colour = GOLD,
		icon = "Calendar",
		window = AdventRules.WINDOW,
		open = function()
			UI.open(AdventRules.WINDOW)
		end,
		bang = function()
			local view = adventView()
			return view ~= nil and AdventBoardRules.bang(view.running == true, view.today)
		end,
	},
	{
		-- (walkUpStands, issue 2320) Derek: "When they walk nearby, have it auto open"
		name = "Stall",
		on = function()
			return walkUpOn() and LiveFlags.isOn(TownStallRules.FLAG)
		end,
		drawn = walkUpOn,
		models = oneStand("Stall"),
		colour = Color3.fromHex("8FD16A"),
		icon = "TownPinStall",
		reach = TownStallRules.REACH,
		settle = true,
		prompt = "StallPrompt", -- TownStallController's
		window = TownStallRules.WINDOW,
		open = function()
			local stall = controllers.TownStallController
			if stall then
				stall.open()
			end
		end,
	},
	{
		name = "Feedback",
		-- (feedbackWalkUp, issue 2418) off, the mailbox keeps its hand prompt only
		on = function()
			return walkUpOn() and FeedbackRules.walkUpOn(LiveFlags.isOn)
		end,
		drawn = walkUpOn,
		models = oneStand(FeedbackRules.MAILBOX_STATION),
		colour = Color3.fromHex("7EC8FF"),
		icon = "TownPinFeedback",
		settle = true,
		prompt = "FeedbackPrompt", -- FeedbackStandController's
		window = "Feedback",
		open = function()
			local stand = controllers.FeedbackStandController
			if stand then
				stand.openByRing()
			else
				UI.openFeedback()
			end
		end,
	},
	{
		name = "EventBooth",
		on = function()
			return walkUpOn() and UI.boothOffered()
		end,
		drawn = walkUpOn,
		models = oneStand("EventBooth"),
		colour = GOLD,
		icon = "TownPinEventBooth",
		settle = true,
		window = "EventBooth",
		open = function()
			UI.open("EventBooth")
		end,
		bang = function()
			return UI.boothReady()
		end,
	},
	{
		-- (groupStand, issue 2341) the group reward stand: the Gift card (Join the group, then the free pet) until the
		-- gift is claimed; after that its ring opens nothing and the card stays in the menu. (freePetOpen, issue 3592)
		-- with that switch on its ring always opens the card, and its "!" is any gift on it that can be claimed now
		name = "Group",
		town = GroupStandRules.STATION,
		on = function()
			return walkUpOn() and GroupStandRules.on(LiveFlags.isOn)
		end,
		drawn = walkUpOn,
		models = oneStand(GroupStandRules.STATION),
		colour = Color3.fromHex("C9A7F0"), -- the dais's lilac carpet
		icon = "TownPinGift",
		settle = true,
		window = GiftViewRules.WINDOW,
		opens = function()
			return GroupStandRules.opens(
				player:GetAttribute(GiftRules.CLAIMED_ATTRIBUTE) == true,
				LiveFlags.isOn(GroupStandRules.OPEN_FLAG)
			)
		end,
		open = function()
			local cards = controllers.GiftCardController
			if cards then
				cards.open()
			end
		end,
		bang = function()
			if LiveFlags.isOn(GroupStandRules.OPEN_FLAG) then
				return GroupStandRules.ready(GroupStandRules.read(function(name: string): unknown
					return player:GetAttribute(name)
				end))
			end
			return GroupStandRules.waiting(
				player:GetAttribute(GiftRules.LIT_ATTRIBUTE) == true,
				player:GetAttribute(GiftRules.CLAIMED_ATTRIBUTE) == true
			)
		end,
	},
	{
		-- (expeditionRing, issue 3720) the Expedition check-in's half ring mat, on the player's own plot only
		name = "Expedition",
		on = function()
			local expeditions = controllers.ExpeditionController
			return ExpeditionDeskRules.ringOn(LiveFlags.isOn)
				and expeditions ~= nil
				and expeditions.ready() == true
		end,
		drawn = function()
			return false
		end,
		models = function()
			local desks = controllers.ExpeditionDeskController
			local desk: Model? = if desks then desks.desk() else nil
			return if desk then { desk } else {}
		end,
		own = function(model: Model): (Vector3?, number?)
			local spot = model:FindFirstChild(ExpeditionDeskRules.PROMPT_SPOT, true)
			if spot and spot:IsA("Attachment") then
				return (spot :: Attachment).WorldPosition, ExpeditionDeskRules.RING_RADIUS
			end
			return nil, nil
		end,
		ownBang = true,
		colour = Color3.fromHex("8FE3C8"),
		icon = "Paw",
		settle = true,
		prompt = ExpeditionDeskRules.PROMPT_NAME, -- ExpeditionController's
		window = ExpeditionViewRules.WINDOW,
		open = function()
			UI.open(ExpeditionViewRules.WINDOW)
		end,
	},
}

local function ownRingAt(model: Model, ending: string): Vector3?
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and string.sub(item.Name, -#ending) == ending then
			return (item :: BasePart).Position
		end
	end
	return nil
end

local function prompts(station: Station, model: Model, off: boolean)
	local name = station.prompt
	if name == nil then
		return
	end
	local prompt = model:FindFirstChild(name, true)
	if prompt and prompt:IsA("ProximityPrompt") then
		(prompt :: ProximityPrompt).Enabled = not off
	end
end

local function outsideSpa(): boolean
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local feet = if root and root:IsA("BasePart") then (root :: BasePart).Position else nil
	local slot = SpaLayout.slotOf(player)
	-- (doorMarks, issue 3518) outside as soon as the own spa's roof is no longer over the player
	local roofed: boolean? = if feet and LiveFlags.isOn(ReadyBangViewRules.DOOR_FLAG)
		then OwnRoof.over(feet)
		else nil
	return ReadyBangViewRules.outside(
		feet,
		if slot then SpaLayout.slotFrame(slot).Position else nil,
		roofed
	)
end

-- The slow pass: find every stand, place and draw its ring, hang its "!" and switch its prompt.
local function survey()
	local found: { Spot } = {}
	local drawnRings: { { spot: Spot, middle: Vector3, picture: StandRing.Picture? } } = {}
	local tutorialDone = player:GetAttribute(OutdoorWalkRules.ATTRIBUTE) == true
	local layout = LiveFlags.isOn(TownPropRules.LAYOUT_FLAG)
	local front = layout and LiveFlags.isOn(TownPropRules.FRONT_FLAG)
	local back = front and LiveFlags.isOn(TownPropRules.BACK_FLAG)
	-- (softMarks, issue 3301) a stand's "!" only while the player is outside their own spa
	local soft = LiveFlags.isOn(ReadyBangViewRules.SOFT_FLAG)
	local outside = soft and outsideSpa()
	for _, station in STATIONS do
		local on = station.on()
		local drawn = on and station.drawn()
		for _, model in station.models() do
			local ringStands = false
			local asset = model:GetAttribute(TownPropRules.ASSET_ATTRIBUTE)
			local solid = if drawn
					and layout
					and type(asset) == "string"
				then TownPropRules.bodyOf(asset)
				else nil
			local around = if solid and type(asset) == "string"
				then TownPropRules.ringRadius(asset)
				else nil
			-- (ringBack, issue 3598) with ringBack the stand stands further back and its ring may be smaller
			local size: number?, ahead: number? = nil, nil
			if solid and front and type(asset) == "string" then
				-- (freePetStand, issue 3600) by its station on the square: the free pet stand's BACK_RINGS ring is "Gift"'s
				size, ahead = TownPropRules.frontRing(station.town or station.name, asset, back)
			end
			if solid and size and ahead then
				-- (ringFront, issue 3527) the ring in front of the station, its picture in the middle
				StandRing.hideOwn(model, true)
				local radius = WalkUpRules.fit(size, ahead, station.reach)
				local middle = StandRing.ahead(model, solid.at, ahead, radius)
				local spot = {
					station = station,
					model = model,
					x = middle.X,
					z = middle.Z,
					radius = radius,
				}
				table.insert(found, spot)
				table.insert(drawnRings, { spot = spot, middle = middle })
				ringStands = true
			elseif solid and around then
				-- (stationLayout, issue 2567) the ring centred on the station, round it
				StandRing.hideOwn(model, true)
				local radius = WalkUpRules.fitAround(around, station.reach)
				local middle, picture = StandRing.around(model, solid.at, solid.size.Z / 2, radius)
				local spot = {
					station = station,
					model = model,
					x = middle.X,
					z = middle.Z,
					radius = radius,
				}
				table.insert(found, spot)
				table.insert(drawnRings, { spot = spot, middle = middle, picture = picture })
				ringStands = true
			elseif drawn then
				StandRing.hideOwn(model, true)
				local middle, offset = StandRing.place(model, WalkUpRules.RADIUS, ANCHORS)
				if middle then
					local radius = WalkUpRules.fit(WalkUpRules.RADIUS, offset, station.reach)
					-- with a smaller ring the middle moves in, so it still touches the stand's front
					local again = StandRing.place(model, radius, ANCHORS) or middle
					local spot = {
						station = station,
						model = model,
						x = again.X,
						z = again.Z,
						radius = radius,
					}
					table.insert(found, spot)
					table.insert(drawnRings, { spot = spot, middle = again })
					ringStands = true
				else
					StandRing.clear(model)
				end
			else
				StandRing.clear(model)
				StandRing.hideOwn(model, false)
				local ending = station.ring
				local measure = station.own
				local at: Vector3?, radius: number? = nil, nil
				if on and measure then
					at, radius = measure(model)
				elseif on and ending then
					at = ownRingAt(model, ending)
				end
				if at and radius then
					table.insert(found, {
						station = station,
						model = model,
						x = at.X,
						z = at.Z,
						radius = radius,
					})
					ringStands = true
				elseif at then
					table.insert(found, {
						station = station,
						model = model,
						x = at.X,
						z = at.Z,
						radius = WalkUpRules.radiusOf(model:GetAttribute("RingRadius")),
					})
					ringStands = true
				end
			end
			prompts(station, model, ringStands)
			if station.ownBang then
				continue
			end
			local bang = station.bang
			ReadyBang.set(
				model,
				on and bang ~= nil and ReadyBangViewRules.shows(bang(), tutorialDone, soft, outside)
			)
		end
	end
	-- drawn rings kept apart, then drawn
	local rings: { WalkUpRules.Ring } = {}
	for k, entry in drawnRings do
		rings[k] = { x = entry.spot.x, z = entry.spot.z, radius = entry.spot.radius }
	end
	local radii = WalkUpRules.apart(rings)
	for k, entry in drawnRings do
		entry.spot.radius = radii[k]
		StandRing.draw(
			entry.spot.model,
			entry.middle,
			radii[k],
			entry.spot.station.colour,
			entry.spot.station.icon,
			entry.picture
		)
	end
	spots = found
end

local function calm(): boolean
	return player:GetAttribute(OutdoorWalkRules.ATTRIBUTE) == true
		and not WalkUpRules.carried(
			player:GetAttribute(CarryRules.ATTRIBUTE),
			LiveFlags.isOn(WalkUpRules.DOOR_FLAG)
		)
		and not UI.busy()
		and not UI.washing()
end

local function look()
	looks += 1
	if looks % SLOW_EVERY == 1 then
		survey()
	end
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local at: Vector3? = if root and root:IsA("BasePart") then (root :: BasePart).Position else nil
	-- each station's nearest copy
	local near: { [string]: { distance: number, radius: number } } = {}
	if at then
		for _, spot in spots do
			if spot.model.Parent == nil then
				continue
			end
			local distance = math.sqrt((spot.x - at.X) ^ 2 + (spot.z - at.Z) ^ 2)
			local best = near[spot.station.name]
			if best == nil or distance - spot.radius < best.distance - best.radius then
				near[spot.station.name] = { distance = distance, radius = spot.radius }
			end
		end
	end
	if LiveFlags.isOn(OWN_FLAG) then
		-- (ringKeepsOwn, issue 3113) a ring's window the player shut by hand is theirs from then on: walking off later
		-- must not close the same window they opened again by hand (the HUD's Shop after the Codes ring's Shop)
		for _, station in STATIONS do
			if opened[station.name] and not UI.isOpen(station.window) then
				opened[station.name] = nil
			end
		end
	end
	local free: boolean? = nil -- read once a look, only when a station needs it
	local early = time() < WalkUpRules.SETTLE_SECONDS
	local wants: { { name: string, distance: number, radius: number } } = {}
	local nextStates: { [string]: WalkUpRules.State } = {}
	for _, station in STATIONS do
		local here = near[station.name]
		if free == nil and here ~= nil then
			free = calm()
		end
		local state = states[station.name] or WalkUpRules.ARRIVED
		local nextState, action = WalkUpRules.step(
			state,
			if here then here.distance else nil,
			if here then here.radius else WalkUpRules.RADIUS,
			free == true,
			station.settle == true and early
		)
		nextStates[station.name] = nextState
		local opens = station.opens
		if action == "open" and here and (opens == nil or opens()) then
			table.insert(
				wants,
				{ name = station.name, distance = here.distance, radius = here.radius }
			)
		elseif action == "close" then
			if opened[station.name] and UI.isOpen(station.window) then
				UI.close(station.window)
			end
			opened[station.name] = nil
		end
	end
	-- where rings still touch only the nearer opens; the other visit counts as served
	local chosen = WalkUpRules.pick(wants)
	for _, station in STATIONS do
		states[station.name] = nextStates[station.name]
		if station.name == chosen then
			opened[station.name] = true
			station.open()
		end
	end
end

function WalkUpController.Init(all: { [string]: any })
	controllers = all
end

function WalkUpController.Start()
	task.spawn(function()
		while true do
			task.wait(WalkUpRules.LOOK_SECONDS)
			local ok, problem = pcall(function()
				look()
				return nil :: any
			end)
			if not ok then
				warn(`[WalkUp] {problem}`)
			end
		end
	end)
end

return WalkUpController
