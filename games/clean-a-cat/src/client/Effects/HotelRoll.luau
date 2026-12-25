--!strict
-- HotelRoll: the checkout roll scene at the hotel room (switch hotelRoll, issue 1860; cat-hotel-2.md "The roll scene";
-- Derek: "have a animation/vfx scene with a roll for what you get when you claim them, the longer the stay the better
-- the rewards chances"). The server has already rolled and saved the reward when HotelPaid arrives; this only shows
-- it, about 3 seconds at the room:
--   1. the guest's suitcase hops out from the bed to the room's front, the cat (its clean sitting model) walking out
--      beside it and staying there for the rest of the scene,
--   2. it pops open with a sparkle and a board over it spins the stay's reward pictures past in a row,
--   3. the row slows and stops on the reward, which pops with a burst in its colour, and the coins rise from it.
-- A tap on the board skips to the end. Reduced Motion: no hop and no spin, one card with the reward.
-- The reel is built from the very list the stay could roll (HotelRules.rollList for its length), so the pictures that
-- spin past are the ones its button showed. Client only and cosmetic: it gives nothing and waits for nothing.
--
--   HotelRoll.picture(reward) -> string                  the Icons name of the reward's picture
--   HotelRoll.reel(list, reward, rounds) -> { string }   pure: the rewards in the row, ending on `reward`
--   HotelRoll.spin(t, seconds, last) -> number           pure: the row's place (1 to last) at t seconds, easing out
--   HotelRoll.hop(u) -> number                           pure: the suitcase's lift at u (0 to 1) of its hop, in studs
--   HotelRoll.start(isOn)                                 binds once
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local HotelViewRules = require(Shared:WaitForChild("HotelViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local HotelRoll = {}

HotelRoll.FLAG = "hotelRoll"
HotelRoll.STATION = "Hotel"
HotelRoll.ROOM_PREFIX = "SpotHotelRoom" -- the top of each bed
HotelRoll.SIGN_PREFIX = "SpotHotelSign" -- over each room's front
HotelRoll.HOP = 0.6 -- seconds the suitcase takes to hop out
HotelRoll.HOP_HIGH = 1.4 -- studs at the top of the hop
HotelRoll.SPIN = 1.7 -- seconds the row spins
HotelRoll.ROUNDS = 3 -- times the whole list goes past before it stops
HotelRoll.CAT_SIDE = 1.6 -- studs the guest walks out beside the suitcase
HotelRoll.HOLD = 1.2 -- seconds the result stays
HotelRoll.CARD = 1.8 -- Reduced Motion: seconds the one card stays
HotelRoll.SHOWN = 3 -- tiles across the board
HotelRoll.BOARD = Vector2.new(7.5, 3.2) -- studs
HotelRoll.FOLDER = "CleanACat_Fx_HotelRoll"
HotelRoll.ICONS = table.freeze({
	payFive = "Coins",
	payTwice = "Coins",
	crateRoyal = "Crate",
	crateGarden = "Crate",
	crateBubble = "Crate",
	supply3 = "SupplyShampoo",
	none = "Coins",
}) :: { [string]: string }
HotelRoll.COLOURS = table.freeze({
	payFive = Color3.fromRGB(255, 196, 46),
	payTwice = Color3.fromRGB(255, 222, 110),
	crateRoyal = Color3.fromRGB(255, 176, 40),
	crateGarden = Color3.fromRGB(110, 200, 110),
	crateBubble = Color3.fromRGB(110, 186, 255),
	supply3 = Color3.fromRGB(255, 150, 200),
	none = Color3.fromRGB(214, 206, 196),
}) :: { [string]: Color3 }

-- The Icons name of `reward`'s picture; with crateNow (issue 4617) a crate shows its own kind's.
function HotelRoll.picture(reward: string): string
	local crate: string? = HotelViewRules.REWARD_CRATES[reward]
	if crate and LiveFlags.isOn(CrateRules.NOW_FLAG) then
		return CrateRules.icon(crate)
	end
	return HotelRoll.ICONS[reward] or "Coins"
end

function HotelRoll.reel(list: { string }, reward: string, rounds: number): { string }
	local out: { string } = {}
	if #list > 0 then
		for _ = 1, math.max(rounds, 0) do
			for _, item in list do
				table.insert(out, item)
			end
		end
	end
	table.insert(out, reward)
	return out
end

function HotelRoll.spin(t: number, seconds: number, last: number): number
	if seconds <= 0 or t >= seconds then
		return last
	end
	local u = math.clamp(t / seconds, 0, 1)
	local eased = 1 - (1 - u) ^ 3
	return 1 + (last - 1) * eased
end

function HotelRoll.hop(u: number): number
	local k = math.clamp(u, 0, 1)
	return 4 * HotelRoll.HOP_HIGH * k * (1 - k)
end

local bound = false

function HotelRoll.start(isOn: () -> boolean)
	if bound then
		return
	end
	bound = true
	local player = Players.LocalPlayer
	if player == nil then
		return
	end
	local Effects = require(script.Parent) :: any
	local Audio = require(script.Parent.Parent:WaitForChild("Audio")) :: any
	local Icons = require(
		script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons")
	) :: any

	-- each room's last stay length: the stay has left the state by the time it pays
	local minutesOf: { [number]: number } = {}
	Remotes.event(HotelRules.STATE_EVENT).OnClientEvent:Connect(function(raw: unknown)
		local state = HotelViewRules.clean(raw)
		for key, stay in state.stays do
			local room = tonumber(key)
			if room then
				minutesOf[room] = HotelRules.minutesOf(stay)
			end
		end
	end)

	local function spot(hotel: Model, name: string): Attachment?
		local found = hotel:FindFirstChild(name, true)
		return if found and found:IsA("Attachment") then found :: Attachment else nil
	end

	local function holder(): Folder
		local found = Workspace:FindFirstChild(HotelRoll.FOLDER)
		if found and found:IsA("Folder") then
			return found :: Folder
		end
		local made = Instance.new("Folder")
		made.Name = HotelRoll.FOLDER
		made.Parent = Workspace
		return made
	end

	local function prop(name: string): Model?
		local assets = ReplicatedStorage:FindFirstChild("Assets")
		local found = if assets then assets:FindFirstChild(name, true) else nil
		if found == nil or not found:IsA("Model") then
			return nil
		end
		local model: Model = (found :: Model):Clone() :: Model
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				local part = d :: BasePart
				part.Anchored = true
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
			elseif d:IsA("Script") or d:IsA("LocalScript") then
				d:Destroy()
			end
		end
		return model
	end

	local function tile(parent: Instance, reward: string, index: number): Frame
		local box = Instance.new("Frame")
		box.Name = `Tile{index}`
		box.AnchorPoint = Vector2.new(0.5, 0.5)
		box.Size = UDim2.fromScale(0.86 / HotelRoll.SHOWN, 0.62)
		box.BackgroundColor3 = HotelRoll.COLOURS[reward] or HotelRoll.COLOURS.none
		box.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.22, 0)
		corner.Parent = box
		local pic = Instance.new("ImageLabel")
		pic.Name = "Pic"
		pic.BackgroundTransparency = 1
		pic.AnchorPoint = Vector2.new(0.5, 0.5)
		pic.Position = UDim2.fromScale(0.5, 0.5)
		pic.Size = UDim2.fromScale(0.8, 0.8)
		pic.SizeConstraint = Enum.SizeConstraint.RelativeYY
		pic.ScaleType = Enum.ScaleType.Fit
		pic.Image = Icons.IMAGES[HotelRoll.picture(reward)] or ""
		pic.Parent = box
		box.Parent = parent
		return box
	end

	local playing = false

	local function play(room: number, coins: number, reward: string, kind: string?)
		local hotel = SpaLayout.station(HotelRoll.STATION)
		if hotel == nil then
			return
		end
		local sign = spot(hotel, HotelRoll.SIGN_PREFIX .. room)
		local bed = spot(hotel, HotelRoll.ROOM_PREFIX .. room)
		if sign == nil then
			return
		end
		local front = sign.WorldPosition - Vector3.new(0, 2.6, 0)
		local reduced = Effects.reducedMotion()
		local minutes = minutesOf[room] or 0
		local list: { string } = {}
		for _, chance in HotelRules.rollList(minutes, HotelRules.typesHere(LiveFlags.isOn)) do
			table.insert(list, chance.reward)
		end
		local row: { string } = if reduced
			then { reward }
			else HotelRoll.reel(list, reward, HotelRoll.ROUNDS)
		local colour = HotelRoll.COLOURS[reward] or HotelRoll.COLOURS.none
		playing = true

		local anchor = Instance.new("Part")
		anchor.Name = `Room{room}`
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.CanTouch = false
		anchor.Transparency = 1
		anchor.Size = Vector3.new(0.2, 0.2, 0.2)
		anchor.CFrame = CFrame.new(front + Vector3.new(0, 1.2, 0))
		anchor.Parent = holder()

		local gui = Instance.new("BillboardGui")
		gui.Name = "CleanACat_HotelRoll"
		gui.Adornee = anchor
		gui.Size = UDim2.fromScale(HotelRoll.BOARD.X, HotelRoll.BOARD.Y)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 1.6, 0)
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		gui.MaxDistance = 140
		gui.ResetOnSpawn = false
		gui.Active = true
		gui.Enabled = false
		local board = Instance.new("TextButton")
		board.Name = "Board"
		board.Text = ""
		board.AutoButtonColor = false
		board.Size = UDim2.fromScale(1, 1)
		board.BackgroundColor3 = Color3.fromRGB(255, 248, 236)
		board.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.18, 0)
		corner.Parent = board
		board.Parent = gui
		local window = Instance.new("Frame")
		window.Name = "Window"
		window.BackgroundTransparency = 1
		window.Size = UDim2.fromScale(1, 0.78)
		window.ClipsDescendants = true
		window.Parent = board
		local words = Instance.new("TextLabel")
		words.Name = "Words"
		words.BackgroundTransparency = 1
		words.AnchorPoint = Vector2.new(0.5, 1)
		words.Position = UDim2.fromScale(0.5, 0.97)
		words.Size = UDim2.fromScale(0.94, 0.24)
		words.Font = Enum.Font.FredokaOne
		words.TextScaled = true
		words.TextColor3 = Color3.fromRGB(92, 64, 51)
		words.Text = ""
		words.Parent = board
		local tiles: { Frame } = {}
		for i, item in row do
			table.insert(tiles, tile(window, item, i))
		end
		local function lay(at: number)
			for i, box in tiles do
				local x = 0.5 + (i - at) / HotelRoll.SHOWN
				box.Position = UDim2.fromScale(x, 0.5)
				box.Visible = x > -0.3 and x < 1.3
			end
		end
		lay(1)
		local playerGui = player:FindFirstChildOfClass("PlayerGui")
		gui.Parent = playerGui or anchor

		local skipped = false
		local landed = false
		board.Activated:Connect(function()
			skipped = true
		end)

		local function land()
			if landed then
				return
			end
			landed = true
			lay(#row)
			local last = tiles[#tiles]
			last.Size = UDim2.fromScale(1.15 * 0.86 / HotelRoll.SHOWN, 0.72)
			local stroke = Instance.new("UIStroke")
			stroke.Color = colour
			stroke.Thickness = 3
			stroke.Parent = last
			local name = HotelViewRules.REWARD_WORDS[reward] or ""
			words.Text = if reward == "none" then `+{coins} coins` else `{name}! +{coins} coins`
			Effects.burst("revealSparkle", anchor.Position + Vector3.new(0, 1.6, 0), colour)
			if reward ~= "none" then
				Effects.burst("revealSparkle", anchor.Position + Vector3.new(0, 2.2, 0), colour)
			end
			pcall(function()
				Audio.play(if reward == "none" then "coinPop" else "giftClaim")
			end)
		end

		local catCopy: Model? = nil
		local function run()
			-- 1. the suitcase hops out to the room's front (not with Reduced Motion, nor without a bed spot or model)
			local case = if reduced or bed == nil then nil else prop(HotelRules.SUITCASE_ASSET)
			if case and bed then
				local from = bed.WorldPosition
				local size = case:GetExtentsSize()
				local lift = Vector3.new(0, size.Y / 2, 0)
				case:PivotTo(CFrame.new(from + lift))
				case.Parent = anchor.Parent
				-- the guest walks out beside it: this device's own copy (the server's guest is gone at checkout)
				local cat: Model? = if kind then prop(`CleanACat_Cat_{kind}_Sit`) else nil
				local catLift = if cat
					then Vector3.new(0, cat:GetExtentsSize().Y / 2, 0)
					else Vector3.zero
				local side = (front - from) * Vector3.new(1, 0, 1)
				local look = if side.Magnitude > 1e-3 then side.Unit else Vector3.new(0, 0, -1)
				local beside = look:Cross(Vector3.yAxis) * HotelRoll.CAT_SIDE
				if cat then
					cat:PivotTo(CFrame.lookAt(from + catLift, from + catLift + look))
					cat.Parent = anchor.Parent
					catCopy = cat
				end
				local start = os.clock()
				while not skipped do
					local u = (os.clock() - start) / HotelRoll.HOP
					if u >= 1 then
						break
					end
					local at = from:Lerp(front, u) + lift + Vector3.new(0, HotelRoll.hop(u), 0)
					case:PivotTo(
						CFrame.new(at) * CFrame.Angles(0, 0, math.rad(25) * math.sin(u * math.pi))
					)
					if cat then
						-- a beat behind the case, in small steps
						local k = math.clamp(u * 1.15 - 0.15, 0, 1)
						local step = 0.25 * math.abs(math.sin(k * math.pi * 4))
						local p = from:Lerp(front + beside, k) + catLift + Vector3.new(0, step, 0)
						cat:PivotTo(CFrame.lookAt(p, p + look))
					end
					RunService.PreRender:Wait()
				end
				-- 2. it pops open
				Effects.burst("revealSparkle", front + lift)
				pcall(function()
					Audio.play("coinPop")
				end)
				case:Destroy()
			end
			gui.Enabled = true
			if reduced then
				land()
				task.wait(HotelRoll.CARD)
			else
				local start = os.clock()
				while not skipped do
					local t = os.clock() - start
					if t >= HotelRoll.SPIN then
						break
					end
					lay(HotelRoll.spin(t, HotelRoll.SPIN, #row))
					RunService.PreRender:Wait()
				end
				-- 3. it stops on the reward
				land()
				-- a tap that skipped the spin still leaves the result up: only a second tap closes it early
				skipped = false
				local hold = os.clock()
				while not skipped and os.clock() - hold < HotelRoll.HOLD do
					RunService.PreRender:Wait()
				end
			end
		end
		task.spawn(function()
			xpcall(run, function(err: unknown)
				warn("HotelRoll:", err)
			end)
			gui:Destroy()
			anchor:Destroy()
			if catCopy then
				catCopy:Destroy()
			end
			playing = false
		end)
	end

	Remotes.event("HotelPaid").OnClientEvent:Connect(
		function(
			rawRoom: unknown,
			rawCoins: unknown,
			rawGift: unknown,
			_text: unknown,
			rawKind: unknown
		)
			if not isOn() or not HotelRules.bigHere(LiveFlags.isOn) then
				return
			end
			if
				type(rawRoom) ~= "number"
				or type(rawCoins) ~= "number"
				or type(rawGift) ~= "string"
			then
				return
			end
			local reward = rawGift :: string
			local known: Color3? = HotelRoll.COLOURS[reward]
			if known == nil then
				return
			end
			-- Claim all pays several rooms at once: one scene at a time, the first one
			if playing then
				return
			end
			local room, coins = math.floor(rawRoom :: number), math.floor(rawCoins :: number)
			xpcall(function()
				play(room, coins, reward, if type(rawKind) == "string" then rawKind else nil)
			end, function(err: unknown)
				playing = false
				warn("HotelRoll:", err)
			end)
		end
	)
end

return HotelRoll
