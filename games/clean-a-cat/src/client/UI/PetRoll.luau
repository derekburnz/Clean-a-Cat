--!strict
-- PetRoll: the side scrolling roll as a crate opens (switch petRoll, issue 1246). A strip of pet cards slides under a
-- gold marker, slows and stops on the pet the server already picked (RollRules.strip: the cards next to the stop are
-- never rarer than that pet, so there is no near miss). The roll is the same length for every pet. A tap skips it,
-- except on the player's first opening. Reduced Motion: no slide, the strip shows stopped on the pet at once.
--
--   PetRoll.play(strip, canSkip, done, heading?, faces?)   shows the strip over the screen (its own ScreenGui), then calls
--                                        done() once it is gone; `heading` (crateShelf, issue 2622) names the crate
--                                        opening, "Opening Garden Crate", in place of "Opening your crate..."
--                                        `faces` (decorRoll, issue 4508) draws cards that are not pets: each strip
--                                        id's name, picture, colour and landing tier (the Decor Crate's pieces)
--   PetRoll.isPlaying() -> boolean
--   PetRoll.justRolled() -> boolean      (crateFlow) a roll is playing or landed in the last few seconds: the pet card
--                                        that follows it shows the pet at once, with no second crate opening
-- (crateFlow, issue 3741; CrateFlowRules) with the switch on, the roll starts smooth from still once its strip has
-- drawn, ticks as cards pass the marker, lands bigger for a rarer pet and fades out into the pet card.
-- (padRolls, issue 4416) on a controller A and B skip it too, and the hint wears A's picture (UI/PadRolls).
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateFlowRules = require(Shared:WaitForChild("CrateFlowRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Moments = require(Shared:WaitForChild("Moments"))
local RollRules = require(Shared:WaitForChild("RollRules"))
local SceneSkips = require(Shared:WaitForChild("SceneSkips"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local DeviceWords = require(script.Parent:WaitForChild("DeviceWords"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local PadKey = require(script.Parent:WaitForChild("PadKey"))
local PadRolls = require(script.Parent:WaitForChild("PadRolls"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))

local PetRoll = {}

-- (decorRoll, issue 4508) how a card that is no pet looks, and the tier its landing plays (CrateFlowRules.burstAt)
export type Face = { name: string, icon: string, colour: Color3, tier: number }

local CARD = Vector2.new(124, 150) -- design px
local GAP = 12
local BAND_H = 190
local HOLD = 0.9 -- seconds the won card stays big before the reveal
local DIM = 0.4
local PAD_KEY = 28 -- design px: (padRolls) the button's picture beside "Press to skip"

local playing = false
local landedAt = -math.huge -- (crateFlow) os.clock() of the last landing

function PetRoll.isPlaying(): boolean
	return playing
end

function PetRoll.justRolled(): boolean
	return playing or os.clock() - landedAt < CrateFlowRules.ROLLED_FOR
end

-- (crateFlow) one of the roll's sounds through client/Audio, required on the first sound (as GlobeOpen's chime)
local function sound(cue: string, pitch: number?)
	local client = (script.Parent :: Instance).Parent
	local audio = if client then client:FindFirstChild("Audio") else nil
	if audio == nil or not audio:IsA("ModuleScript") then
		return
	end
	local ok, Audio = pcall(require, audio)
	if ok and type(Audio) == "table" and type((Audio :: any).play) == "function" then
		(Audio :: any).play(cue, if pitch then { pitch = pitch } else nil)
	end
end

-- (crateFlow) whether the pictures of cards `first` to `last` have loaded; a picture the gate cannot tell is loaded
local function picturesIn(cards: { Frame }, first: number, last: number): boolean
	for index = math.max(first, 1), math.min(last, #cards) do
		for _, piece in cards[index]:GetDescendants() do
			if piece:IsA("ImageLabel") and (piece :: any).IsLoaded == false then
				return false
			end
		end
	end
	return true
end

local function card(kind: string, parent: Instance, index: number, face: Face?): Frame
	local rarity = CrateRules.rarityOf(kind) or "Common"
	local box = Instance.new("Frame")
	box.Name = `Card{index}`
	box.Size = UDim2.fromOffset(CARD.X, CARD.Y)
	box.Position = UDim2.fromOffset((index - 1) * (CARD.X + GAP), 0)
	box.BackgroundColor3 = Kit.WHITE
	Kit.corner(box, UDim.new(0, 16))
	local edge = Kit.stroke(box, 4)
	edge.Color = if face then face.colour else Kit.RARITY[rarity] or Kit.INK
	local pic = Instance.new("Frame")
	pic.Name = "Pic"
	pic.BackgroundTransparency = 1
	pic.AnchorPoint = Vector2.new(0.5, 0)
	pic.Position = UDim2.new(0.5, 0, 0, 10)
	pic.Size = UDim2.fromOffset(CARD.X - 30, CARD.X - 30)
	pic.Parent = box
	if face then
		Icons.draw(face.icon, pic)
	else
		Portraits.draw(kind, rarity, pic, true)
	end
	local name = Instance.new("TextLabel")
	name.Name = "Name"
	name.BackgroundTransparency = 1
	name.Font = Kit.FONT
	name.TextColor3 = Kit.INK
	name.TextSize = 20
	name.AnchorPoint = Vector2.new(0.5, 1)
	name.Position = UDim2.new(0.5, 0, 1, -8)
	name.Size = UDim2.new(1, -10, 0, 24)
	name.Text = if face then face.name else kind
	if face then
		-- a decor name is longer than a pet's ("Bubble Wallpaper"): two lines under the picture
		name.TextSize = 17
		name.TextWrapped = true
		name.Position = UDim2.new(0.5, 0, 1, -5)
		name.Size = UDim2.new(1, -10, 0, 40)
	else
		Kit.shrinkToFit(name, 20)
	end
	name.Parent = box
	box.Parent = parent
	return box
end

function PetRoll.play(
	strip: { string },
	canSkip: boolean,
	done: () -> (),
	heading: string?,
	faces: { [string]: Face }?
)
	playing = true
	local flow = LiveFlags.isOn(CrateFlowRules.FLAG)
	if flow then
		-- (crateFlow) Derek, 2026-12-21: "cant click to skip pet crate opening for first crate fix that": a tap skips
		-- every opening, the first included
		canSkip = true
	end
	local screen = Instance.new("ScreenGui")
	screen.Name = "CleanACat_PetRoll"
	screen.DisplayOrder = 50
	screen.IgnoreGuiInset = true
	-- (issue 2275) the whole screen, under the notch too: a cover kept to the safe area leaves a bar at
	-- each side of a notch phone held sideways
	screen.ScreenInsets = Enum.ScreenInsets.None
	-- each frame draws over its parent: a new ScreenGui is Global, so the cards (ZIndex 1) hid under the band (51)
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.ResetOnSpawn = false
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local root: Instance = screen
	local gui = Instance.new("Frame")
	gui.Name = "PetRoll"
	gui.Size = UDim2.fromScale(1, 1)
	gui.BackgroundColor3 = Color3.new(0, 0, 0)
	gui.BackgroundTransparency = DIM
	gui.ZIndex = 50
	gui.Parent = root

	local scale, _ = Kit.screenScale()
	local band = Instance.new("Frame")
	band.Name = "Band"
	band.AnchorPoint = Vector2.new(0.5, 0.5)
	band.Position = UDim2.fromScale(0.5, 0.5)
	band.Size = UDim2.new(1, 0, 0, BAND_H * scale)
	band.BackgroundColor3 = Kit.CREAM
	band.ClipsDescendants = true
	band.ZIndex = 51
	band.Parent = gui
	local bandScale = Instance.new("UIScale")
	bandScale.Scale = 1
	bandScale.Parent = band

	local row = Instance.new("Frame")
	row.Name = "Row"
	row.BackgroundTransparency = 1
	row.AnchorPoint = Vector2.new(0, 0.5)
	row.Size = UDim2.fromOffset(#strip * (CARD.X + GAP), CARD.Y)
	row.Parent = band
	local rowScale = Instance.new("UIScale")
	rowScale.Scale = scale
	rowScale.Parent = row
	local cards: { Frame } = {}
	for index, kind in strip do
		cards[index] = card(kind, row, index, if faces then faces[kind] else nil)
	end

	-- the gold marker over the middle: a frame round the middle card, and a notch above and below
	local marker = Instance.new("Frame")
	marker.Name = "Marker"
	marker.AnchorPoint = Vector2.new(0.5, 0.5)
	marker.Position = UDim2.fromScale(0.5, 0.5)
	marker.Size = UDim2.fromOffset((CARD.X + 10) * scale, (CARD.Y + 10) * scale)
	marker.BackgroundTransparency = 1
	marker.ZIndex = 53
	Kit.corner(marker, UDim.new(0, 18))
	local ring = Kit.stroke(marker, 5)
	ring.Color = Kit.GOLD
	marker.Parent = band

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Font = Kit.FONT
	title.TextColor3 = Kit.WHITE
	title.TextStrokeTransparency = 0.3
	title.TextSize = 34 * scale
	title.AnchorPoint = Vector2.new(0.5, 1)
	title.Position = UDim2.new(0.5, 0, 0.5, -(BAND_H / 2 + 12) * scale)
	title.Size = UDim2.new(1, 0, 0, 40 * scale)
	title.Text = heading or "Opening your crate..."
	title.ZIndex = 52
	title.Parent = gui

	local skip: TextButton? = nil
	local skipHint: TextLabel? = nil
	local skipKey: Frame? = nil -- (padRolls)
	if canSkip then
		local button = Instance.new("TextButton")
		button.Name = "Skip"
		button.BackgroundTransparency = 1
		button.Size = UDim2.fromScale(1, 1)
		button.Text = ""
		button.ZIndex = 54
		button.Parent = gui
		local hint = Instance.new("TextLabel")
		hint.Name = "Hint"
		hint.BackgroundTransparency = 1
		hint.Font = Kit.FONT
		hint.TextColor3 = Kit.WHITE
		hint.TextStrokeTransparency = 0.4
		hint.TextSize = 22 * scale
		hint.AnchorPoint = Vector2.new(0.5, 0)
		hint.Position = UDim2.new(0.5, 0, 0.5, (BAND_H / 2 + 12) * scale)
		hint.Size = UDim2.new(1, 0, 0, 28 * scale)
		hint.Text = "Tap to skip"
		DeviceWords.follow(hint) -- (deviceWords) Press to skip on a controller, Click with a mouse
		hint.ZIndex = 52
		hint.Parent = gui
		skip = button
		skipHint = hint
		if PadRolls.showing() then
			-- (padRolls) the button that skips, left of the words; it goes with them
			local key = PadKey.new(Enum.KeyCode.ButtonA, math.round(PAD_KEY * scale), "PadKey")
			key.AnchorPoint = Vector2.new(1, 0.5)
			key.Parent = hint
			skipKey = key
			local function beside()
				key.Position = UDim2.new(0.5, -hint.TextBounds.X / 2 - 8 * scale, 0.5, 0)
			end
			hint:GetPropertyChangedSignal("TextBounds"):Connect(beside)
			beside()
		end
	end

	-- (crateFlow) the band's words and cards seen (0) to gone (1), for the grow in and the fade out
	local function fadeOut(k: number)
		title.TextTransparency = k
		title.TextStrokeTransparency = 0.3 + 0.7 * k
		band.BackgroundTransparency = k
		ring.Transparency = k
		for _, box in cards do
			box.BackgroundTransparency = k
		end
		for _, piece in row:GetDescendants() do
			if piece:IsA("ImageLabel") then
				(piece :: ImageLabel).ImageTransparency = k
			elseif piece:IsA("TextLabel") then
				(piece :: TextLabel).TextTransparency = k
			elseif piece:IsA("UIStroke") then
				(piece :: UIStroke).Transparency = k
			elseif piece:IsA("Frame") then
				local frame = piece :: Frame
				if frame.Name == "Portrait" then
					frame.BackgroundTransparency = k
				elseif k > 0 and (frame.Name:sub(1, 4) == "Glow" or frame.Name == "Beam") then
					-- RollBurst's glow and rays fade with the rest
					frame.BackgroundTransparency = math.max(frame.BackgroundTransparency, k)
				end
			end
		end
		local hint = skipHint
		if hint then
			hint.TextTransparency = k
			hint.TextStrokeTransparency = 0.4 + 0.6 * k
		end
		local key = skipKey
		if key then
			key.Visible = k < 0.5
		end
	end

	-- where the row sits so card `at` (a float) is in the middle of the band
	local step = (CARD.X + GAP) * scale
	local function place(at: number)
		local width = band.AbsoluteSize.X
		row.Position = UDim2.new(0, width / 2 - (at - 1) * step - CARD.X * scale / 2, 0.5, 0)
	end
	local from = 3
	local to = RollRules.LAND
	local started = os.clock()
	local skipped = Comfort.reducedMotion()
	local letGoPad: (() -> ())? = nil
	if skip then
		local function press()
			if not skipped then
				SceneSkips.skipped:Fire("crate_roll", os.clock() - started, 0) -- (sceneSkip, issue 1398)
			end
			skipped = true
		end
		skip.Activated:Connect(press)
		-- (padRolls) nothing rings the clear button over the screen, so a controller's A and B press it here
		letGoPad = PadRolls.hold(screen, {
			[Enum.KeyCode.ButtonA] = press,
			[Enum.KeyCode.ButtonB] = press,
		})
	end
	local finished = false
	local function finish()
		if finished then
			return
		end
		finished = true
		if letGoPad then
			letGoPad() -- the pet's card has its own A and B (UI/RewardPop)
		end
		-- (issue 1812) the roll has landed: nothing is left to skip, and the card's own "Tap to close" sits in the
		-- same place, so the two never show at once
		if skipHint then
			skipHint.Visible = false
		end
		place(to)
		local face = if faces then faces[strip[to]] else nil
		title.Text = `You got {if face then face.name else strip[to]}!`
		local won = cards[to]
		won.ZIndex = 55
		-- (issue 2275) grow from the card's middle: a UIScale grows a box from its anchor, so from the top left corner
		-- the card slid down and right out of the gold frame and the band cut off its outline's bottom
		won.AnchorPoint = Vector2.new(0.5, 0.5)
		won.Position = UDim2.fromOffset((to - 1) * (CARD.X + GAP) + CARD.X / 2, CARD.Y / 2)
		if flow then
			if face == nil then
				landedAt = os.clock()
			end
			local rarity = CrateRules.rarityOf(strip[to]) or "Common"
			local tier = if face then face.tier else CrateFlowRules.tier(rarity)
			local burst = CrateFlowRules.burstAt(tier)
			-- Effects/RollBurst reads these (it cannot require Kit): the pet's colour and its tier
			won:SetAttribute("BurstTier", tier)
			won:SetAttribute(
				"BurstColour",
				if face then face.colour else Kit.RARITY[rarity] or Kit.GOLD
			)
			sound(burst.chime, burst.pitch)
			local extra = burst.extra
			if extra then
				sound(extra)
			end
			if not Comfort.reducedMotion() and (burst.flash or burst.shake) then
				local flash: Frame? = nil
				if burst.flash and not Comfort.lessSparkle() then
					local white = Instance.new("Frame")
					white.Name = "Flash"
					white.Size = UDim2.fromScale(1, 1)
					white.BackgroundColor3 = Color3.new(1, 1, 1)
					white.BackgroundTransparency = 1
					white.BorderSizePixel = 0
					white.ZIndex = 54
					white.Parent = band
					flash = white
				end
				local lit = os.clock()
				local wobble: RBXScriptConnection
				wobble = RunService.RenderStepped:Connect(function()
					local t = os.clock() - lit
					if flash then
						flash.BackgroundTransparency = 1 - CrateFlowRules.flash(t)
					end
					if burst.shake then
						band.Position = UDim2.new(0.5, CrateFlowRules.shake(t) * scale, 0.5, 0)
					end
					if
						t >= math.max(CrateFlowRules.FLASH, CrateFlowRules.SHAKE)
						or band.Parent == nil
					then
						wobble:Disconnect()
						band.Position = UDim2.fromScale(0.5, 0.5)
						if flash then
							flash:Destroy()
						end
					end
				end)
			end
		end
		Moments.PetRollLanded:Fire(won, strip[to])
		local grow = Instance.new("UIScale")
		grow.Parent = won
		local popAt = os.clock()
		local pop: RBXScriptConnection
		pop = RunService.RenderStepped:Connect(function()
			local t = os.clock() - popAt
			grow.Scale = if t < 0.15
				then 1 + 0.2 * t / 0.15
				elseif t < 0.3 then 1.2 - 0.08 * (t - 0.15) / 0.15
				else 1.12
			if t >= 0.3 then
				pop:Disconnect()
			end
		end)
		if flow then
			-- (crateFlow) the roll fades out as the pet card comes up over it: one moment, not two
			task.delay(CrateFlowRules.HOLD, function()
				playing = false
				if face == nil then
					landedAt = os.clock() -- a pet card may follow; decor has none
				end
				done()
				local fading = os.clock()
				local fade: RBXScriptConnection
				fade = RunService.RenderStepped:Connect(function()
					local k = math.clamp((os.clock() - fading) / CrateFlowRules.FADE, 0, 1)
					gui.BackgroundTransparency = DIM + (1 - DIM) * k
					bandScale.Scale = 1 - 0.08 * k
					fadeOut(k)
					if k >= 1 or screen.Parent == nil then
						fade:Disconnect()
						screen:Destroy()
					end
				end)
			end)
			return
		end
		task.delay(HOLD, function()
			screen:Destroy()
			playing = false
			done()
		end)
	end
	place(from)
	if flow then
		-- (crateFlow) warm the strip's pictures now, so they are in by the time their cards pass
		local pictures: { Instance } = {}
		for _, piece in row:GetDescendants() do
			if piece:IsA("ImageLabel") then
				table.insert(pictures, piece)
			end
		end
		task.spawn(function()
			pcall(function()
				ContentProvider:PreloadAsync(pictures)
			end)
		end)
		sound("crateOpen")
		local still = Comfort.reducedMotion()
		local opened = os.clock()
		local clock = 0
		local running = false
		local passed = from
		if not still then
			bandScale.Scale = 0.6
			fadeOut(1)
		end
		local move: RBXScriptConnection
		move = RunService.RenderStepped:Connect(function(dt: number)
			if screen.Parent == nil then
				move:Disconnect()
				return
			end
			if skipped then
				move:Disconnect()
				bandScale.Scale = 1
				fadeOut(0)
				finish()
				return
			end
			if not running then
				-- the band grows in while the strip draws and its first pictures come in; the clock waits
				local u = math.clamp((os.clock() - opened) / CrateFlowRules.INTRO, 0, 1)
				local e = 1 - (1 - u) * (1 - u)
				if not still then
					bandScale.Scale = 0.6 + 0.4 * e
					fadeOut(1 - e)
				end
				local waited = os.clock() - opened
				if
					u >= 1
					and (
						waited >= CrateFlowRules.WAIT_MAX
						or picturesIn(cards, from - 3, from + CrateFlowRules.FIRST_CARDS - 3)
					)
				then
					running = true
					started = os.clock()
				end
				return
			end
			clock += CrateFlowRules.step(dt)
			local share = CrateFlowRules.at(clock, RollRules.SECONDS)
			local at = from + (to - from) * share
			place(at)
			local card = CrateFlowRules.cardAt(at)
			if card ~= passed then
				passed = card
				sound("tapClick", CrateFlowRules.TICK_PITCH)
			end
			if share >= 1 then
				move:Disconnect()
				finish()
			end
		end)
		return
	end
	local move: RBXScriptConnection
	move = RunService.RenderStepped:Connect(function()
		if skipped then
			move:Disconnect()
			finish()
			return
		end
		local share = RollRules.at(os.clock() - started)
		place(from + (to - from) * share)
		if share >= 1 then
			move:Disconnect()
			finish()
		end
	end)
end

return PetRoll
