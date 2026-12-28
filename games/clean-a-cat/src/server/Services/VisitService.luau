--!strict
-- VisitService: visiting and the friend bonus (VisitRules, issue 520).
--   - Visiting (switch visiting): each owner's setting is save.visiting (on for a new save), shown on the Player
--     attribute VisitorsAllowed for the Settings card, and changed with RequestVisiting(on). While a spa is closed to
--     visitors, any other player found inside it is moved out to the pavement in front, a few times a second, with a
--     notice once a minute. Every spa action already acts only on the player's own spa, so a visitor can never wash,
--     pick, take or block anything.
--   - An empty spa (switch visitSpas, issue 4692): players walk into each other's spas, so whoever is still inside
--     when the owner leaves the game is put out on the pavement the same way, and nobody is shut in.
--   - The friend bonus (switch friendBonus): who in the server is a Roblox friend of whom is asked once per pair
--     (Player:IsFriendsWithAsync, cached for the session); each player's count shows on FriendsHere for the HUD, and
--     VisitService.friends(player) gives it to SpaService's pay.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FriendViewRules = require(Shared:WaitForChild("FriendViewRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local VisitRules = require(Shared:WaitForChild("VisitRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local KEEP_OUT_SECONDS = 0.25
local NOTICE_SECONDS = 60 -- a visitor moved out hears why at most this often

local VisitService = {}

-- friendsWith[a][b]: whether a and b are Roblox friends, as Roblox said this session.
local friendsWith: { [Player]: { [Player]: boolean } } = {}
local noticed: { [Player]: number } = {}
local leftAt: { [number]: number } = {} -- (visitSpas) by plot slot: when its last owner left

local function visitingOn(): boolean
	return LiveFlags.isOn(VisitRules.FLAG)
end

local function friendsOn(): boolean
	return LiveFlags.isOn(VisitRules.FRIEND_FLAG)
end

-- Friends of `player` in the server now; 0 while friendBonus is off.
function VisitService.friends(player: Player): number
	if not friendsOn() then
		return 0
	end
	local count = 0
	local mine: { [Player]: boolean } = friendsWith[player] or {}
	for other, yes in mine do
		if yes and other.Parent == Players then
			count += 1
		end
	end
	return count
end

-- Whether Roblox said `a` and `b` are friends this session (false until it has answered). Any switch.
function VisitService.areFriends(a: Player, b: Player): boolean
	local mine: { [Player]: boolean } = friendsWith[a] or {}
	return mine[b] == true
end

-- Whether `owner` lets visitors into their spa: always while the visiting switch is off (nobody is kept out then).
function VisitService.open(owner: Player): boolean
	if not visitingOn() then
		return true
	end
	local save = DataService.get(owner)
	return save ~= nil and save.visiting
end

local function showFriends(player: Player)
	local value = if friendsOn() then VisitService.friends(player) else nil
	if player:GetAttribute(VisitRules.FRIENDS_ATTRIBUTE) ~= value then
		player:SetAttribute(VisitRules.FRIENDS_ATTRIBUTE, value)
	end
end

local function showSetting(player: Player)
	local save = DataService.get(player)
	local value = if visitingOn() and save then save.visiting else nil
	if player:GetAttribute(VisitRules.ALLOWED_ATTRIBUTE) ~= value then
		player:SetAttribute(VisitRules.ALLOWED_ATTRIBUTE, value)
	end
end

-- Asks Roblox about `player` and every other player in the server it has not asked about yet. Yields.
local function meet(player: Player)
	friendsWith[player] = friendsWith[player] or {}
	for _, other in Players:GetPlayers() do
		if other == player or (friendsWith[player] :: any)[other] ~= nil then
			continue
		end
		local ok, yes = pcall(function()
			return player:IsFriendsWithAsync(other.UserId)
		end)
		if player.Parent ~= Players then
			return
		end
		local friend = ok and yes == true
		local mine = friendsWith[player]
		if mine and other.Parent == Players then -- `other` may have left during the yield (issue 2947)
			mine[other] = friend
		end
		local theirs = friendsWith[other]
		if theirs then
			theirs[player] = friend
		end
		showFriends(other)
	end
	showFriends(player)
end

local function onSetting(player: Player, raw: unknown)
	if not visitingOn() then
		return
	end
	local value = VisitRules.cleanSetting(raw)
	local save = DataService.get(player)
	if value == nil or save == nil or save.visiting == value then
		return
	end
	save.visiting = value
	Telemetry.event(player, "visiting_set", if value then 1 else 0)
	showSetting(player)
end

-- Puts `visitor` out on the pavement in front of the plot at `pivot` when they stand where `within` says, and tells them
-- `why` once a minute at most.
local function putOut(visitor: Player, pivot: CFrame, within: (Vector3) -> boolean, why: string)
	local character = visitor.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not (root and root:IsA("BasePart")) then
		return
	end
	local at = pivot:PointToObjectSpace((root :: BasePart).Position)
	if not within(at) then
		return
	end
	if LiveFlags.isOn(VisitRules.PUT_OUT_FLAG) then
		-- (issue 4914) facing the shut spa; their device turns the camera behind them (RespawnCameraController)
		local to = VisitRules.outside(pivot);
		(character :: Model):PivotTo(to)
		visitor:SetAttribute(VisitRules.PUT_OUT_TO, to)
		visitor:SetAttribute(VisitRules.PUT_OUT_AT, Workspace:GetServerTimeNow())
	else
		local out = pivot * CFrame.new(VisitRules.OUTSIDE); -- facing the street, away from the closed door
		(character :: Model):PivotTo(
			CFrame.lookAt(out.Position, out.Position + Vector3.new(0, 0, -1))
		)
	end
	local now = os.clock()
	if now - (noticed[visitor] or -math.huge) >= NOTICE_SECONDS then
		noticed[visitor] = now
		NetService.notice(visitor, why)
	end
end

-- Moves every other player out of each spa that is closed to visitors.
local function keepOut()
	if not visitingOn() then
		return
	end
	-- (switch closedAll, issue 4410) the whole walk-in room is closed, and the hotel behind it
	local room = LiveFlags.isOn(VisitRules.CLOSED_FLAG) and SpaLayout.inside()
	for _, owner in Players:GetPlayers() do
		local save = DataService.get(owner)
		local slot = SpaLayout.slotOf(owner)
		if save == nil or save.visiting or slot == nil then
			continue
		end
		local hotel = HotelRules.open(save.stations, save.expansionUnlocked == true)
		for _, visitor in Players:GetPlayers() do
			if visitor ~= owner then
				putOut(visitor, SpaLayout.slotFrame(slot), function(at: Vector3): boolean
					return VisitRules.inside(at, room, hotel)
				end, `{owner.DisplayName}'s spa is closed to visitors right now`)
			end
		end
	end
end

-- (switch visitSpas, issue 4692) Moves players out of each spa nobody has: its owner left while they looked around.
-- A player with no plot of their own yet is still on their way to it (PlotService), so they are left alone.
local function clearEmpty()
	if
		not LiveFlags.isOn(VisitRules.WALK_IN_FLAG)
		or ReplicatedStorage:GetAttribute(SpaLayout.PLACED_ATTRIBUTE) ~= true
	then
		return
	end
	local taken: { [number]: boolean } = {}
	local visitors: { Player } = {}
	for _, player in Players:GetPlayers() do
		local slot = SpaLayout.slotOf(player)
		if slot then
			taken[slot] = true
			table.insert(visitors, player)
		end
	end
	local room = SpaLayout.inside()
	for slot = 1, SpaLayout.PLOT_COUNT do
		if taken[slot] then
			continue
		end
		local left = leftAt[slot]
		local since = if left then os.clock() - left else nil
		for _, visitor in visitors do
			putOut(visitor, SpaLayout.slotFrame(slot), function(at: Vector3): boolean
				return VisitRules.leftInside(at, room, since)
			end, "The owner went home, so this spa is shut")
		end
	end
end

-- (switch inviteChip, issue 1776) The client's report that the invite chip showed, or that the player tapped it and
-- Roblox's invite window opened. Logged only: nothing is paid or changed for an invite.
local function onReportInvite(player: Player, rawResult: unknown)
	local result = Guard.oneOf(rawResult, FriendViewRules.INVITE_RESULTS)
	if result == nil or not LiveFlags.isOn(FriendViewRules.INVITE_FLAG) then
		return
	end
	Telemetry.event(player, `invite_{result}`, 1)
end

function VisitService.Init(_services: { [string]: any }) end

function VisitService.Start()
	NetService.on("RequestVisiting", { perSecond = 1, burst = 3 }, onSetting)
	NetService.on(FriendViewRules.INVITE_REMOTE, { perSecond = 1, burst = 2 }, onReportInvite)
	DataService.onLoaded:Connect(function(player: Player, _save: SaveSchema.Save)
		showSetting(player)
	end)
	Players.PlayerAdded:Connect(meet)
	for _, player in Players:GetPlayers() do
		task.spawn(meet, player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		local slot = SpaLayout.slotOf(player)
		if slot then
			leftAt[slot] = os.clock()
		end
		friendsWith[player] = nil
		noticed[player] = nil
		for other, mine in friendsWith do
			mine[player] = nil
			if other ~= player then
				task.defer(showFriends, other)
			end
		end
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. VisitRules.FLAG)
		:Connect(function()
			for _, player in Players:GetPlayers() do
				showSetting(player)
			end
		end)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. VisitRules.FRIEND_FLAG)
		:Connect(function()
			for _, player in Players:GetPlayers() do
				showFriends(player)
			end
		end)
	task.spawn(function()
		while true do
			task.wait(KEEP_OUT_SECONDS)
			keepOut()
			clearEmpty()
		end
	end)
end

return VisitService
