--!strict
-- PhotoFx: the photo moment made cinematic (issue 862; Derek, 2026-11-26: "have an led
-- flash red a couple times speeding up then flash go off and print a picture out the back after").
--
-- When the player taps Model-Agent's photo camera (switch photoCamera), ScrubController takes the camera away at once
-- while the server pays. This module keeps a look-alike copy standing in its place for the beat, then lets it go:
--
--   0.00 to 0.46 s  a small red light on the camera's top blinks three times, each gap shorter, a soft tick each
--   0.55 s          the flash: a soft white light at the lens and a mild brighten of the screen (never full white),
--                   with the camera's shutter sound
--   from 0.62 s     a small photo card ticks out of the camera in TICK_STEPS small steps over TICK_SECONDS, a soft click
--                   each, developing from dark to white as it comes, then stays there. No drop. (Derek 2026-12-03, issue
--                   1584: "it should just be like a polaroid printer slow image ticking out the back and then done
--                   doesn't even need to fall out"; made faster on 2026-12-04, issue 1722, and 2026-12-09, issue 2599.)
--
-- The wash's bubble wipe back to the spa waits for the card to be out (BubbleWipe asks PhotoFx.left), since in the
-- first build it covered the screen before the flash (Sync's capture, 2026-11-26).
--
-- Comfort: Reduced Motion or Less sparkle (UI/Comfort) skip the screen brighten; the light at the lens stays soft.
-- It only listens: the copy is made when the camera model leaves within PRESS_WINDOW of a tap, and is dropped at once
-- if the real camera comes back (the server could not pay). AudioController skips the PhotoTaken shutter while a beat
-- plays (PhotoFx.playing), so the shutter sounds once, at the flash.
--
-- Switch washFinal (issue 3214, round 6 of the wash loop polish; Sync's timing run saw no print at all: the small card
-- lay flat out of the camera's back, which points at the screen's side, while the cat's poof and then the recap card
-- took the eye). Read at each tap: the blinks and the flash take Shared.WashFinalRules.LEAD (0.22 s in place of
-- 0.62), the ticks take TICK_SECONDS again, and the card stands up out of the camera's top
-- with its face to the player's view, leaning back a little, so the photo is seen developing as it ticks out.
--
-- Switch printBack (issue 3901): that upright card slides out of the camera's back instead, standing straight with its
-- face to the player's view, and the big print pops out from there (PhotoBeatRules.backMiddle).
--
-- Switch bigPrint (issue 3229; the final wash check measured that upright card at about 15 x 20 px on a phone). Read
-- at each tap: as the print starts, Effects/BigPrint pops a large copy of the photo, the clean cat's
-- portrait in it, out of the camera's top onto this beat's screen layer, and flies it into the recap card as the
-- print ends. No timing here changes. With switch printGone too (issue 3500) it is gone before the print's end, so it
-- never draws over the recap card.
--
--   PhotoFx.at(t) -> Beat         pure: the beat's state at t seconds
--   PhotoFx.done() -> number      pure: seconds the whole beat takes
--   PhotoFx.tickSeconds() -> number  pure: seconds the card takes to come out
--   PhotoFx.tickSlide(s) -> number  pure: how far out the ticking card is, s from 0 to 1 through the print
--   PhotoFx.playing() -> boolean  a beat is running now
--   PhotoFx.left() -> number      seconds until the running beat's card is all the way out (0 when none plays)
--   PhotoFx.start()               binds once
--   PhotoFx.press()               (washNoWait) a camera about to snap by itself counts as a tap
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local PhotoFx = {}

PhotoFx.CAMERA_NAME = "PhotoCamera" -- ScrubController's copy of CleanACat_Prop_PhotoCamera
PhotoFx.PRESS_WINDOW = 0.4 -- seconds: the camera leaving this soon after a tap is the photo being taken
PhotoFx.BLINKS = { 0, 0.2, 0.34 } :: { number } -- blink starts: each gap shorter (0.2, then 0.14)
PhotoFx.BLINK_ON = 0.1
PhotoFx.FLASH_AT = 0.55
PhotoFx.FLASH_SECONDS = 0.25
PhotoFx.FLASH_LIGHT = 4 -- PointLight brightness at the peak
PhotoFx.SCREEN_PEAK = 0.3 -- the screen brighten at its peak: 1 minus this is the white frame's transparency
PhotoFx.PRINT_AT = 0.62
PhotoFx.TICK_SECONDS = 0.84 -- the whole tick out
PhotoFx.TICK_STEPS = 5
PhotoFx.TICK_MOVE = 0.35 -- share of each step spent moving; the rest it rests
PhotoFx.TICK_HOLD = 0.7 -- it stays out, done, before the stand-in camera goes
PhotoFx.TICK_CARD = Vector3.new(0.9, 0.03, 0.6) -- smaller than the camera's body (1.4 wide, 0.7 deep)
PhotoFx.TICK_OUT = 0.45 -- studs the card ends out of the back; the rest stays in the slot
PhotoFx.TICK_RAISE = 0.12 -- studs above the body's middle
PhotoFx.DARK = Color3.fromHex("3A3A44") -- an undeveloped card
PhotoFx.WHITE = Color3.fromHex("FFFDF7")
PhotoFx.LED = Color3.fromHex("FF3B4E")

export type Beat = {
	led: boolean, -- the red light is lit
	flash: number, -- 0 to 1, the flash's strength
	slide: number, -- 0 to 1, how far the card is out of the back
	develop: number, -- 0 to 1, how far the card has gone from dark to white
}

-- (switch loopQuick, issue 3183) read at each tap: the same ticks over LoopQuickRules.PRINT_SECONDS (0.6 s), so
-- the recap card can follow the photo in about 1.2 s with the print still seen
local loopQuick = false
-- (switch washFinal, issue 3214) read at each tap too: the short lead-in, the full ticks and the upright card
local final = false
local beat = false -- (switch photoBeat, issue 3736) read at each tap too
local sooner = false -- (switch cardSooner, issue 3901) read at each tap too
local move = false -- (switch photoMove, issue 5192) read at each tap too

local function finalRules(): any
	return require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("WashFinalRules")
	) :: any
end

-- The beat's lead-in: when each blink starts, how long one is lit, when the flash goes and when the print starts.
local function lead(): ({ number }, number, number, number)
	if final then
		local short = finalRules().LEAD
		return short.blinks, short.blinkOn, short.flashAt, short.printAt
	end
	return PhotoFx.BLINKS, PhotoFx.BLINK_ON, PhotoFx.FLASH_AT, PhotoFx.PRINT_AT
end

function PhotoFx.tickSeconds(): number
	local LoopQuickRules = require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("LoopQuickRules")
	) :: any
	local full = PhotoFx.TICK_SECONDS
	local was = finalRules().printSeconds(final, full, LoopQuickRules.printSeconds(loopQuick, full))
	-- (switch photoBeat, issue 3736) a longer print, so the big print is seen before the recap card
	return require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PhotoBeatRules")
	).printSeconds(beat, was, sooner, move) -- (cardSooner, photoMove) shorter, so the card comes sooner
end

function PhotoFx.done(): number
	local _, _, _, printAt = lead()
	return printAt + PhotoFx.tickSeconds() + PhotoFx.TICK_HOLD
end

-- The card's way out in TICK_STEPS small steps: each one a short move, then a rest (0 to 1).
function PhotoFx.tickSlide(s: number): number
	local n = PhotoFx.TICK_STEPS
	local x = math.clamp(s, 0, 1) * n
	local step = math.min(math.floor(x), n - 1)
	local u = math.clamp((x - step) / PhotoFx.TICK_MOVE, 0, 1)
	return (step + u * u * (3 - 2 * u)) / n
end

function PhotoFx.at(t: number): Beat
	local blinks, blinkOn, flashAt, printAt = lead()
	local led = false
	for _, start in blinks do
		if t >= start and t < start + blinkOn then
			led = true
		end
	end
	local f = (t - flashAt) / PhotoFx.FLASH_SECONDS
	local flash = if f < 0 or f >= 1 then 0 else (1 - f) * (1 - f) -- sharp on, soft off
	local s = math.clamp((t - printAt) / PhotoFx.tickSeconds(), 0, 1)
	return { led = led, flash = flash, slide = PhotoFx.tickSlide(s), develop = s }
end

local running = 0
local latestBegan = -math.huge

function PhotoFx.playing(): boolean
	return running > 0
end

function PhotoFx.left(): number
	if running <= 0 then
		return 0
	end
	local _, _, _, printAt = lead()
	return math.max(0, printAt + PhotoFx.tickSeconds() - (os.clock() - latestBegan))
end

local function quiet(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
end

local function play(source: Model, still: boolean, sameBack: () -> boolean)
	local Client = script.Parent.Parent
	local Audio = require(Client:WaitForChild("Audio")) :: any
	local LiveFlags = require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("LiveFlags")
	) :: any
	loopQuick = LiveFlags.isOn("loopQuick") == true
	final = LiveFlags.isOn(finalRules().FLAG) == true
	beat = LiveFlags.isOn("photoBeat") == true
	sooner = LiveFlags.isOn("cardSooner") == true
	move = LiveFlags.isOn("photoMove") == true
	local blinks, _, flashAt, printAt = lead()
	local done = PhotoFx.done()
	local tickOut = PhotoFx.tickSeconds()
	local cardSize = PhotoFx.TICK_CARD

	local copy = source:Clone()
	copy.Name = "CleanACat_Fx_PhotoCamera"
	local pivot = copy:GetPivot()
	local box, size = copy:GetBoundingBox()
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			quiet(d :: BasePart)
		elseif
			d:IsA("Script")
			or d:IsA("LocalScript")
			-- (photoBeat) the tapped camera's yellow outline does not stay on its stand-in
			or (beat and d.Name == "PH_PhotoTapOutline")
		then
			d:Destroy()
		end
	end
	-- the camera's own frame: its front (-Z) is the lens, +Z the back; heights from the bounding box
	local look = pivot.Rotation
	local front = look.LookVector -- ScrubController turns the camera's front (-Z) to the tub: the lens side
	local top = box.Position + Vector3.yAxis * (size.Y / 2)
	local folder = Instance.new("Folder")
	folder.Name = "CleanACat_Fx_Photo"

	local led = Instance.new("Part")
	led.Name = "Led"
	led.Shape = Enum.PartType.Ball
	led.Size = Vector3.new(0.28, 0.28, 0.28)
	led.Material = Enum.Material.Neon
	led.Color = PhotoFx.LED
	led.Transparency = 1
	quiet(led)
	-- Model-Agent's attachments when the model has them (Led on the top, PrintSlot at the back facing out)
	local ledMark = copy:FindFirstChild("Led", true)
	local slotMark = copy:FindFirstChild("PrintSlot", true)
	led.CFrame = if ledMark and ledMark:IsA("Attachment")
		then CFrame.new((ledMark :: Attachment).WorldPosition)
		else CFrame.new(top + front * (size.Z * 0.3) + look.RightVector * (size.X * 0.3))
	led.Parent = folder

	local lensAt = box.Position + front * (size.Z / 2 + 0.1)
	local lens = Instance.new("Part")
	lens.Name = "FlashLight"
	lens.Size = Vector3.new(0.2, 0.2, 0.2)
	lens.Transparency = 1
	quiet(lens)
	lens.CFrame = CFrame.new(lensAt)
	local light = Instance.new("PointLight")
	light.Color = Color3.new(1, 1, 1)
	light.Range = 14
	light.Brightness = 0
	light.Shadows = false
	light.Parent = lens
	lens.Parent = folder

	-- (washFinal) the upright print: only with a camera body to stand in
	local standBody = if final then copy.PrimaryPart else nil
	local standWide, standTall = 0, 0
	if standBody then
		standWide, standTall = finalRules().cardSize(standBody.Size.Z, standBody.Size.Y)
		cardSize = Vector3.new(standWide, PhotoFx.TICK_CARD.Y, standTall)
	end
	local card = Instance.new("Part")
	card.Name = "PhotoCard"
	card.Size = cardSize
	card.Color = PhotoFx.DARK
	card.Material = Enum.Material.SmoothPlastic
	card.Transparency = 1
	quiet(card)
	card.Parent = folder
	-- the slot: the card starts inside the camera's body, behind its back face, and ends TICK_OUT out of it
	local slot = top - Vector3.yAxis * 0.35 - front * (size.Z / 2 - cardSize.Z / 2)
	local outward = -front
	local travel = PhotoFx.TICK_OUT
	local body = copy.PrimaryPart
	if slotMark and slotMark:IsA("Attachment") then
		local mark = (slotMark :: Attachment).WorldCFrame
		outward = Vector3.new(mark.LookVector.X, 0, mark.LookVector.Z).Unit
		slot = mark.Position - outward * (cardSize.Z / 2)
	elseif body then
		local back = body.Position + outward * (body.Size.Z / 2)
		slot = back - outward * (cardSize.Z / 2) + Vector3.yAxis * PhotoFx.TICK_RAISE
	end

	-- (washFinal) the upright print's frame: it rises out of the body's top (`standUp`), its face to the side of the
	-- camera the player looks from (`standFace`), starting all inside the body
	local standUp, standFace, standFrom = Vector3.yAxis, look.RightVector, slot
	if standBody then
		local Final = finalRules()
		local bodyAt = standBody.CFrame
		standUp = bodyAt.UpVector
		standFace = bodyAt.RightVector
		local view = Workspace.CurrentCamera
		if view and (view.CFrame.Position - bodyAt.Position):Dot(standFace) < 0 then
			standFace = -standFace
		end
		standFrom = bodyAt.Position + standUp * (standBody.Size.Y / 2) -- the slot: the middle of the top
		travel = standTall * Final.OUT
	end
	-- (printBack, issue 3901) the slot is the middle of the body's back instead
	local backRules: any = nil
	if standBody and LiveFlags.isOn("printBack") then
		backRules = require(
			game:GetService("ReplicatedStorage")
				:WaitForChild("Shared")
				:WaitForChild("PhotoBeatRules")
		)
		standFrom = standBody.Position + outward * (standBody.Size.Z / 2)
	end

	-- (bigPrint) the large photo on the screen, drawn with Reduced Motion too (it stays still)
	local BigPrint = require(script.Parent:WaitForChild("BigPrint")) :: any
	local bigOn = LiveFlags.isOn(BigPrint.FLAG) == true
	local bigGone = bigOn and LiveFlags.isOn(BigPrint.GONE_FLAG) == true -- (printGone, issue 3500)
	local big: any = nil

	local gui: ScreenGui? = nil
	local white: Frame? = nil
	if not still or bigOn then
		local g = Instance.new("ScreenGui")
		g.Name = "CleanACat_Fx_PhotoFlash"
		g.ResetOnSpawn = false
		g.IgnoreGuiInset = true
		-- (issue 2275) the whole screen, under the notch too: a cover kept to the safe area leaves a bar at
		-- each side of a notch phone held sideways
		g.ScreenInsets = Enum.ScreenInsets.None
		g.DisplayOrder = 40
		if not still then
			local w = Instance.new("Frame")
			w.BorderSizePixel = 0
			w.BackgroundColor3 = Color3.new(1, 1, 1)
			w.BackgroundTransparency = 1
			w.Size = UDim2.fromScale(1, 1)
			w.Active = false
			w.Parent = g
			white = w
		end
		g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		gui = g
	end

	copy.Parent = folder
	folder.Parent = Workspace

	running += 1
	local began = os.clock()
	latestBegan = began
	local steps = 0
	local ticked = 0
	local flashed = false
	local connection: RBXScriptConnection? = nil
	local function finish()
		if connection then
			connection:Disconnect()
			connection = nil
		end
		folder:Destroy()
		if gui then
			gui:Destroy()
		end
		running -= 1
	end
	connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - began
		if t >= done or sameBack() then
			finish()
			return
		end
		local frame = PhotoFx.at(t)
		led.Transparency = if frame.led then 0 else 1
		while ticked < #blinks and t >= blinks[ticked + 1] do
			ticked += 1
			Audio.play("uiClick", { pitch = 1.25 + 0.1 * ticked, at = led })
		end
		if not flashed and t >= flashAt then
			flashed = true
			Audio.play("camera")
		end
		light.Brightness = PhotoFx.FLASH_LIGHT * frame.flash
		if white then
			white.BackgroundTransparency = 1 - PhotoFx.SCREEN_PEAK * frame.flash
		end
		if t >= printAt then
			-- a soft click as each step starts
			local stepAt = math.min(
				math.floor((t - printAt) / tickOut * PhotoFx.TICK_STEPS) + 1,
				PhotoFx.TICK_STEPS
			)
			if still then
				steps = PhotoFx.TICK_STEPS
			end
			while steps < stepAt do
				steps += 1
				Audio.play("tapClick", { pitch = 0.9 + 0.04 * steps, at = card })
			end
		end
		if bigOn and gui and t >= printAt then
			-- (bigPrint) it leaves the camera where the upright card does, else the top of the model
			if big == nil then
				local view = Workspace.CurrentCamera
				local leaves = if standBody then standFrom else top
				local point = if view then view:WorldToViewportPoint(leaves) else Vector3.zero
				local seen = view ~= nil and point.Z > 0
				big = BigPrint.show(
					gui,
					if seen then Vector2.new(point.X, point.Y) else Vector2.new(-1, -1),
					still,
					bigGone,
					move
				)
			end
			big.step(t - printAt, tickOut)
		end
		if t >= printAt and backRules then
			-- (printBack) straight out of the back, upright: -Z runs down the card, +Y is the face to the player
			local share = if still then 1 else frame.slide
			local middle = standFrom + outward * backRules.backMiddle(standWide, share)
			card.CFrame = CFrame.lookAt(middle, middle - standUp, standFace)
			card.Transparency = 0
			card.Color = PhotoFx.DARK:Lerp(PhotoFx.WHITE, frame.develop)
		elseif t >= printAt and standBody then
			-- (washFinal) the card stands up out of the top, its face (the part's top) to the player, and leans
			-- back by the share of it that is out, so it starts straight inside the body
			local share = if still then 1 else frame.slide
			local lean = math.rad(finalRules().LEAN) * share
			local upNow = (standUp * math.cos(lean) - standFace * math.sin(lean)).Unit
			local faceNow = (standFace * math.cos(lean) + standUp * math.sin(lean)).Unit
			-- it turns about the slot (the body's top); the part's -Z runs down the card and its +Y is the face
			local middle = standFrom + upNow * (travel * share - standTall / 2)
			card.CFrame = CFrame.lookAt(middle, middle - upNow, faceNow)
			card.Transparency = 0
			card.Color = PhotoFx.DARK:Lerp(PhotoFx.WHITE, frame.develop)
		elseif t >= printAt then
			local at = slot + outward * (travel * (if still then 1 else frame.slide))
			card.CFrame = CFrame.lookAt(at, at + outward)
			card.Transparency = 0
			card.Color = PhotoFx.DARK:Lerp(PhotoFx.WHITE, frame.develop)
		end
	end)
end

local started = false

local pressedAt = -math.huge -- the last tap, click or gamepad press (PhotoFx.start) or PhotoFx.press

-- (washNoWait, issue 3126) The camera is about to snap by itself (ScrubController.snapSoon): counts as a press, so
-- the flash and print play as for a tap.
function PhotoFx.press()
	pressedAt = os.clock()
end

function PhotoFx.start()
	if started then
		return
	end
	started = true
	local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort")) :: any
	local LiveFlags = require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("LiveFlags")
	)
	UserInputService.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if
			kind == Enum.UserInputType.MouseButton1
			or kind == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.ButtonA
			or (input.KeyCode == Enum.KeyCode.ButtonR2 and LiveFlags.isOn("padGiveUp")) -- the trigger takes it too
		then
			pressedAt = os.clock()
		end
	end)

	local watched: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any -- a gone visit's camera drops out
	local function watch(d: Instance)
		if d.Name ~= PhotoFx.CAMERA_NAME or not d:IsA("Model") or watched[d :: Model] then
			return
		end
		local model = d :: Model
		watched[model] = true
		local lastParent: Instance? = model.Parent
		local lastPivot = model:GetPivot()
		model.AncestryChanged:Connect(function()
			local parent = model.Parent
			if parent ~= nil then
				lastParent, lastPivot = parent, model:GetPivot()
				return
			end
			if
				lastParent == nil
				or os.clock() - pressedAt > PhotoFx.PRESS_WINDOW
				or PhotoFx.playing()
			then
				return
			end
			-- a stand-in where the camera stood; it goes at once if the real one is handed back
			local stand = model:Clone() :: Model
			stand:PivotTo(lastPivot)
			local still = Comfort.reducedMotion() or Comfort.lessSparkle()
			play(stand, still, function()
				return model.Parent ~= nil
			end)
			stand:Destroy()
		end)
	end
	Workspace.DescendantAdded:Connect(watch)
	for _, d in Workspace:GetDescendants() do
		watch(d)
	end
end

return PhotoFx
