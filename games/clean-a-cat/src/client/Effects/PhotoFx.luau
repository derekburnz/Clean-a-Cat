--!strict
-- PhotoFx: the photo moment made cinematic (issue 862, switch photoFx, off by default; Derek, 2026-11-26: "have an led
-- flash red a couple times speeding up then flash go off and print a picture out the back after").
--
-- When the player taps Model-Agent's photo camera (switch photoCamera), ScrubController takes the camera away at once
-- while the server pays. This module keeps a look-alike copy standing in its place for the beat, then lets it go:
--
--   0.00 to 0.46 s  a small red light on the camera's top blinks three times, each gap shorter, a soft tick each
--   0.55 s          the flash: a soft white light at the lens and a mild brighten of the screen (never full white),
--                   with the camera's shutter sound
--   0.62 to 1.07 s  a photo card slides out of the back of the camera, then tips and drops, fading by DONE
--                   Switch slowPrint (Derek 2026-11-29, issue 1252: "should be slow printing out like a polaroid photo"):
--                   it creeps out at a steady pace over SLOW_PRINT_SECONDS, hangs out of the slot for SLOW_HOLD, then
--                   drops; the card starts dark and develops to white as it comes out.
--
--                   Switch printTick (Derek 2026-12-03, issue 1584: "camera picture sticks out front because it's too big
--                   and it makes it look all buggy it should just be like a polaroid printer slow image ticking out the
--                   back and then done doesn't even need to fall out"): a small card, narrower and shorter than the
--                   camera's body, starts inside the body and ticks out of the back in TICK_STEPS small steps over
--                   TICK_SECONDS, a soft click each, developing as it comes, then stays there. No drop. The old card
--                   was 1.5 studs long in a body 0.7 deep, so it stuck out of the lens side from the first frame.
--                   Switch quickPrint (Derek 2026-12-04, issue 1722: "the picture coming out back should be just a
--                   little faster"): the same ticks over QUICK_SHARE of TICK_SECONDS (1.05 s instead of 1.5 s).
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
-- 0.62), the ticks take quickerPrint's 0.84 s again, and with printTick the card stands up out of the camera's top
-- with its face to the player's view, leaning back a little, so the photo is seen developing as it ticks out.
--
-- Switch printBack (issue 3901): that upright card slides out of the camera's back instead, standing straight with its
-- face to the player's view, and the big print pops out from there (PhotoBeatRules.backMiddle).
--
-- Switch bigPrint (issue 3229; the final wash check measured that upright card at about 15 x 20 px on a phone). Read
-- at each tap, with printTick: as the print starts, Effects/BigPrint pops a large copy of the photo, the clean cat's
-- portrait in it, out of the camera's top onto this beat's screen layer, and flies it into the recap card as the
-- print ends. No timing here changes. With switch printGone too (issue 3500) it is gone before the print's end, so it
-- never draws over the recap card.
--
--   PhotoFx.at(t, slow?, tick?, quick?) -> Beat  pure: the beat's state at t seconds (slow: slowPrint; tick:
--                                 printTick; quick: quickPrint)
--   PhotoFx.done(slow?, tick?, quick?) -> number  pure: seconds the whole beat takes
--   PhotoFx.tickSeconds(quick?) -> number  pure: seconds the ticking card takes to come out
--   PhotoFx.tickSlide(s) -> number  pure: how far out the ticking card is, s from 0 to 1 through the print
--   PhotoFx.playing() -> boolean  a beat is running now
--   PhotoFx.left() -> number      seconds until the running beat's card is all the way out (0 when none plays)
--   PhotoFx.slowPlaying() -> boolean   the running beat is a slow print (BubbleWipe then waits longer)
--   PhotoFx.start(isOn)           binds once; isOn() is read at each tap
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
PhotoFx.PRINT_SECONDS = 0.45
PhotoFx.DROP_SECONDS = 0.35
PhotoFx.DONE = PhotoFx.PRINT_AT + PhotoFx.PRINT_SECONDS + PhotoFx.DROP_SECONDS
PhotoFx.SLOW_FLAG = "slowPrint"
PhotoFx.SLOW_PRINT_SECONDS = 2.2 -- a Polaroid's steady crawl out of the slot
PhotoFx.SLOW_HOLD = 0.35 -- it hangs there, all the way out, before it drops
PhotoFx.SLOW_EASE = 0.08 -- share of the crawl spent getting up to speed
PhotoFx.TICK_FLAG = "printTick"
PhotoFx.TICK_SECONDS = 1.5 -- the whole tick out
PhotoFx.QUICK_FLAG = "quickPrint"
PhotoFx.QUICK_SHARE = 0.7 -- (quickPrint, Derek 2026-12-04, issue 1722: "a little faster") 1.5 s becomes 1.05 s
-- (switch quickerPrint, issue 2599, Derek 2026-12-09: "show the camera printing picture just slightly faster") with
-- quickPrint on too, the ticks take QUICKER_SHARE of TICK_SECONDS: 1.5 s becomes 0.84 s (quickPrint alone: 1.05 s).
-- Read at each tap into `quicker`, which tickSeconds uses; the specs, which never tap, keep quickPrint's 1.05 s.
PhotoFx.QUICKER_FLAG = "quickerPrint"
PhotoFx.QUICKER_SHARE = 0.56
PhotoFx.TICK_STEPS = 5
PhotoFx.TICK_MOVE = 0.35 -- share of each step spent moving; the rest it rests
PhotoFx.TICK_HOLD = 0.7 -- it stays out, done, before the stand-in camera goes
PhotoFx.TICK_CARD = Vector3.new(0.9, 0.03, 0.6) -- smaller than the camera's body (1.4 wide, 0.7 deep)
PhotoFx.TICK_OUT = 0.45 -- studs the card ends out of the back; the rest stays in the slot
PhotoFx.TICK_RAISE = 0.12 -- studs above the body's middle
PhotoFx.DARK = Color3.fromHex("3A3A44") -- an undeveloped card
PhotoFx.WHITE = Color3.fromHex("FFFDF7")
PhotoFx.LED = Color3.fromHex("FF3B4E")
PhotoFx.CARD = Vector3.new(1.3, 0.04, 1.5) -- the photo card: width, thickness, length (studs)

export type Beat = {
	led: boolean, -- the red light is lit
	flash: number, -- 0 to 1, the flash's strength
	slide: number, -- 0 to 1, how far the card is out of the back
	drop: number, -- 0 to 1, how far the card has tipped, fallen and faded
	develop: number, -- 0 to 1, how far the card has gone from dark to white (1 when not slow)
}

-- Seconds the card takes to come out, and how long it then hangs before dropping.
local quicker = false -- (quickerPrint) read at each tap
-- (switch loopQuick, issue 3183) read at each tap too: the same ticks over LoopQuickRules.PRINT_SECONDS (0.6 s), so
-- the recap card can follow the photo in about 1.2 s with the print still seen
local loopQuick = false
-- (switch washFinal, issue 3214) read at each tap too: the short lead-in, quickerPrint's ticks and the upright card
local final = false
local beat = false -- (switch photoBeat, issue 3736) read at each tap too
local sooner = false -- (switch cardSooner, issue 3901) read at each tap too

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

function PhotoFx.tickSeconds(quick: boolean?): number
	if not quick then
		return PhotoFx.TICK_SECONDS
	end
	local share = if quicker then PhotoFx.QUICKER_SHARE else PhotoFx.QUICK_SHARE
	local LoopQuickRules = require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("LoopQuickRules")
	) :: any
	local full = PhotoFx.TICK_SECONDS * share
	local was = finalRules().printSeconds(final, full, LoopQuickRules.printSeconds(loopQuick, full))
	-- (switch photoBeat, issue 3736) a longer print, so the big print is seen before the recap card
	return require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PhotoBeatRules")
	).printSeconds(beat, was, sooner) -- (cardSooner) a little shorter, so the card comes sooner
end

local function printTimes(slow: boolean?, tick: boolean?, quick: boolean?): (number, number)
	if tick then
		return PhotoFx.tickSeconds(quick), PhotoFx.TICK_HOLD
	end
	if slow then
		return PhotoFx.SLOW_PRINT_SECONDS, PhotoFx.SLOW_HOLD
	end
	return PhotoFx.PRINT_SECONDS, 0
end

function PhotoFx.done(slow: boolean?, tick: boolean?, quick: boolean?): number
	local out, hold = printTimes(slow, tick, quick)
	local _, _, _, printAt = lead()
	return printAt + out + hold + (if tick then 0 else PhotoFx.DROP_SECONDS)
end

-- (printTick) The card's way out in TICK_STEPS small steps: each one a short move, then a rest (0 to 1).
function PhotoFx.tickSlide(s: number): number
	local n = PhotoFx.TICK_STEPS
	local x = math.clamp(s, 0, 1) * n
	local step = math.min(math.floor(x), n - 1)
	local u = math.clamp((x - step) / PhotoFx.TICK_MOVE, 0, 1)
	return (step + u * u * (3 - 2 * u)) / n
end

-- A steady crawl: eases up to speed over SLOW_EASE of it, then moves at one pace to the end (0 to 1).
local function crawl(s: number): number
	local e = PhotoFx.SLOW_EASE
	local whole = 1 - e / 2
	if s < e then
		return (s * s / (2 * e)) / whole
	end
	return (s - e / 2) / whole
end

function PhotoFx.at(t: number, slow: boolean?, tick: boolean?, quick: boolean?): Beat
	local blinks, blinkOn, flashAt, printAt = lead()
	local led = false
	for _, start in blinks do
		if t >= start and t < start + blinkOn then
			led = true
		end
	end
	local f = (t - flashAt) / PhotoFx.FLASH_SECONDS
	local flash = if f < 0 or f >= 1 then 0 else (1 - f) * (1 - f) -- sharp on, soft off
	local out, hold = printTimes(slow, tick, quick)
	local s = math.clamp((t - printAt) / out, 0, 1)
	if tick then
		return { led = led, flash = flash, slide = PhotoFx.tickSlide(s), drop = 0, develop = s }
	end
	local slide = if slow then crawl(s) else 1 - (1 - s) * (1 - s) * (1 - s) -- ease out: it whirs out and slows
	local d = math.clamp((t - printAt - out - hold) / PhotoFx.DROP_SECONDS, 0, 1)
	return { led = led, flash = flash, slide = slide, drop = d * d, develop = if slow then s else 1 }
end

local running = 0
local latestBegan = -math.huge
local latestSlow = false
local latestTick = false
local latestQuick = false

function PhotoFx.playing(): boolean
	return running > 0
end

-- A slow print (switch slowPrint) is the running beat now.
function PhotoFx.slowPlaying(): boolean
	return running > 0 and (latestSlow or latestTick)
end

function PhotoFx.left(): number
	if running <= 0 then
		return 0
	end
	local out = printTimes(latestSlow, latestTick, latestQuick)
	local _, _, _, printAt = lead()
	return math.max(0, printAt + out - (os.clock() - latestBegan))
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
	local slow = LiveFlags.isOn(PhotoFx.SLOW_FLAG) == true
	local tick = LiveFlags.isOn(PhotoFx.TICK_FLAG) == true
	local quick = LiveFlags.isOn(PhotoFx.QUICK_FLAG) == true
	quicker = LiveFlags.isOn(PhotoFx.QUICKER_FLAG) == true
	loopQuick = LiveFlags.isOn("loopQuick") == true
	final = LiveFlags.isOn(finalRules().FLAG) == true
	beat = LiveFlags.isOn("photoBeat") == true
	sooner = LiveFlags.isOn("cardSooner") == true
	local blinks, _, flashAt, printAt = lead()
	local done = PhotoFx.done(slow, tick, quick)
	local tickOut = PhotoFx.tickSeconds(quick)
	local cardSize = if tick then PhotoFx.TICK_CARD else PhotoFx.CARD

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

	-- (washFinal) the upright print: only with printTick and a camera body to stand in
	local standBody = if final and tick then copy.PrimaryPart else nil
	local standWide, standTall = 0, 0
	if standBody then
		standWide, standTall = finalRules().cardSize(standBody.Size.Z, standBody.Size.Y)
		cardSize = Vector3.new(standWide, PhotoFx.TICK_CARD.Y, standTall)
	end
	local card = Instance.new("Part")
	card.Name = "PhotoCard"
	card.Size = cardSize
	card.Color = if slow or tick then PhotoFx.DARK else PhotoFx.WHITE
	card.Material = Enum.Material.SmoothPlastic
	card.Transparency = 1
	quiet(card)
	card.Parent = folder
	-- the slot: just under the top at the back, the card lying flat along -front (out of the back)
	local slot = top - Vector3.yAxis * 0.35 - front * (size.Z / 2 - PhotoFx.CARD.Z / 2)
	local outward = -front
	if slotMark and slotMark:IsA("Attachment") then
		local mark = (slotMark :: Attachment).WorldCFrame
		outward = Vector3.new(mark.LookVector.X, 0, mark.LookVector.Z).Unit
		slot = mark.Position - outward * (cardSize.Z / 2)
	end
	-- (printTick) the small card starts inside the camera's body, behind its back face, and ends TICK_OUT out of it
	local travel = PhotoFx.CARD.Z * 0.9
	if tick then
		travel = PhotoFx.TICK_OUT
		local body = copy.PrimaryPart
		if slotMark and slotMark:IsA("Attachment") then
			slot = (slotMark :: Attachment).WorldPosition - outward * (cardSize.Z / 2)
		elseif body then
			local back = body.Position + outward * (body.Size.Z / 2)
			slot = back - outward * (cardSize.Z / 2) + Vector3.yAxis * PhotoFx.TICK_RAISE
		end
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

	-- (bigPrint) the large photo on the screen: with printTick only, and drawn with Reduced Motion too (it stays still)
	local BigPrint = require(script.Parent:WaitForChild("BigPrint")) :: any
	local bigOn = tick and LiveFlags.isOn(BigPrint.FLAG) == true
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
	latestSlow = slow
	latestTick = tick
	latestQuick = quick
	local steps = 0
	local ticked = 0
	local flashed = false
	local printed = false
	local halfway = false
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
		local frame = PhotoFx.at(t, slow, tick, quick)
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
		if not printed and t >= printAt then
			printed = true
			if not tick then
				Audio.play("boxRustle", { pitch = if slow then 1.1 else 1.5, at = card })
			end
		end
		if tick and t >= printAt then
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
		if not tick and slow and frame.slide > 0.5 and not halfway then
			halfway = true
			Audio.play("boxRustle", { pitch = 1.15, at = card }) -- the motor's second whirr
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
					bigGone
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
			local out = travel * (if tick and still then 1 else frame.slide)
			local at = slot + outward * out - Vector3.yAxis * (1.6 * frame.drop)
			card.CFrame = CFrame.lookAt(at, at + outward)
				* CFrame.Angles(math.rad(-50 * frame.drop), 0, 0)
			card.Transparency = frame.drop
			if slow or tick then
				card.Color = PhotoFx.DARK:Lerp(PhotoFx.WHITE, frame.develop)
			end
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

function PhotoFx.start(isOn: () -> boolean)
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
				or not isOn()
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
