--!strict
-- BadgeHammer: now and then a little hammer taps the Build button's badge while a build runs (switch badgeHammer,
-- issue 1757). Derek, 2026-12-04: "the symbol is good that it shows that its ongoing but maybe every once in a while
-- have like a little hammer smacking it inside that circle so ppl know its a build progressing and not just there
-- randomy".
--
-- The badge is HUD/SideButtons' "Badge" frame on the Build button (BuildTracker sets it to the Tools picture while a
-- build runs, and to the green tick when it is ready). Every EVERY seconds, while that badge shows the in-progress
-- picture, a small hammer appears at its top right, winds up and taps the picture TAPS times (the picture dips a
-- little on each hit), then fades. The ready tick gets no hammer. It edits nothing in SideButtons: it only adds a
-- child to the badge, which goes with the badge when BuildTracker swaps or clears it.
--
--   comfort  Reduced Motion: no hammer; the still badge already says a build runs
--   picture  the hammer emoji until a group-owned hammer picture passes the image gate (IMAGE)
--
-- Client only and cosmetic: it reads the HUD and decides nothing.
--
--   BadgeHammer.at(t) -> (angle, seen, dip)   pure: the hammer's turn in degrees, how seen it is (0 to 1) and the
--                                              picture's scale at t seconds into one round
--   BadgeHammer.wants(badge) -> boolean       pure on attributes: the badge shows a build in progress
--   BadgeHammer.start(isOn)                   taps every EVERY seconds while isOn() and the badge wants it
local RunService = game:GetService("RunService")

local BadgeHammer = {}

BadgeHammer.FLAG = "badgeHammer"
BadgeHammer.WINDOW = "Build" -- the side button the badge sits on
BadgeHammer.ICON = "Tools" -- the in-progress picture BuildTracker puts on the badge
BadgeHammer.EVERY = 4 -- seconds between rounds: occasional, so it does not distract
BadgeHammer.TAPS = 2
BadgeHammer.RAISE = 0.18 -- seconds to wind up
BadgeHammer.HIT = 0.07 -- seconds to swing down
BadgeHammer.TAP = BadgeHammer.RAISE + BadgeHammer.HIT
BadgeHammer.SHOW = 0.08 -- seconds to fade in at the start
BadgeHammer.HOLD = 0.12 -- seconds it rests on the picture after the last hit
BadgeHammer.FADE = 0.2
BadgeHammer.SECONDS = BadgeHammer.TAPS * BadgeHammer.TAP + BadgeHammer.HOLD + BadgeHammer.FADE
BadgeHammer.UP = 35 -- degrees, wound up
BadgeHammer.DOWN = -20 -- degrees, on the picture
BadgeHammer.DIP = 0.86 -- the picture's scale at the moment of a hit
BadgeHammer.RECOVER = 0.15 -- seconds for the picture to spring back
BadgeHammer.IMAGE = "" -- a group-owned hammer picture once it passes the image gate; empty draws the emoji
local NAME = "CleanACat_Fx_BadgeHammer"
local SQUASH = "CleanACat_Fx_BadgeHammerDip"

function BadgeHammer.at(t: number): (number, number, number)
	if t < 0 or t >= BadgeHammer.SECONDS then
		return BadgeHammer.DOWN, 0, 1
	end
	local swings = BadgeHammer.TAPS * BadgeHammer.TAP
	local angle
	if t < swings then
		local u = t % BadgeHammer.TAP
		if u < BadgeHammer.RAISE then
			angle = BadgeHammer.DOWN + (BadgeHammer.UP - BadgeHammer.DOWN) * u / BadgeHammer.RAISE
		else
			angle = BadgeHammer.UP
				+ (BadgeHammer.DOWN - BadgeHammer.UP)
					* (u - BadgeHammer.RAISE)
					/ BadgeHammer.HIT
		end
	else
		angle = BadgeHammer.DOWN
	end
	local fadeFrom = BadgeHammer.SECONDS - BadgeHammer.FADE
	local seen
	if t < BadgeHammer.SHOW then
		seen = t / BadgeHammer.SHOW
	elseif t > fadeFrom then
		seen = 1 - (t - fadeFrom) / BadgeHammer.FADE
	else
		seen = 1
	end
	-- the picture dips at each hit (the end of each tap) and springs back over RECOVER
	local dip = 1
	for k = 1, BadgeHammer.TAPS do
		local since = t - k * BadgeHammer.TAP
		if since >= 0 and since < BadgeHammer.RECOVER then
			dip = BadgeHammer.DIP + (1 - BadgeHammer.DIP) * since / BadgeHammer.RECOVER
		end
	end
	return angle, seen, dip
end

function BadgeHammer.wants(badge: Instance?): boolean
	if badge == nil then
		return false
	end
	return badge:GetAttribute("Icon") == BadgeHammer.ICON and badge:GetAttribute("Ready") ~= true
end

local function tap(badge: GuiObject)
	if badge:FindFirstChild(NAME) then
		return
	end
	local pic = badge:FindFirstChild("Pic")
	local squash: UIScale? = nil
	if pic then
		local found = pic:FindFirstChild(SQUASH)
		if found and found:IsA("UIScale") then
			squash = found :: UIScale
		else
			local made = Instance.new("UIScale")
			made.Name = SQUASH
			made.Parent = pic
			squash = made
		end
	end
	local function setDip(scale: number)
		local s = squash
		if s then
			s.Scale = scale
		end
	end
	local image: ImageLabel? = nil
	local glyph: TextLabel? = nil
	local hammer: GuiObject
	if BadgeHammer.IMAGE ~= "" then
		local made = Instance.new("ImageLabel")
		made.Image = BadgeHammer.IMAGE
		made.ScaleType = Enum.ScaleType.Fit
		made.ImageTransparency = 1
		image = made
		hammer = made
	else
		local made = Instance.new("TextLabel")
		made.Text = "\u{1F528}" -- a hammer emoji, not words
		made.TextScaled = true
		made.TextTransparency = 1
		glyph = made
		hammer = made
	end
	local function setSeen(seen: number)
		if image then
			image.ImageTransparency = 1 - seen
		end
		if glyph then
			glyph.TextTransparency = 1 - seen
		end
	end
	hammer.Name = NAME
	hammer.BackgroundTransparency = 1
	hammer.AnchorPoint = Vector2.new(0.5, 0.5)
	hammer.Position = UDim2.fromScale(0.82, 0.2)
	hammer.Size = UDim2.fromScale(0.8, 0.8)
	hammer.Rotation = BadgeHammer.DOWN
	hammer.ZIndex = badge.ZIndex + 3
	hammer.Parent = badge

	local began = os.clock()
	local connection: RBXScriptConnection? = nil
	connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - began
		if t >= BadgeHammer.SECONDS or hammer.Parent == nil then
			if connection then
				connection:Disconnect()
				connection = nil
			end
			hammer:Destroy()
			setDip(1)
			return
		end
		local angle, seen, dip = BadgeHammer.at(t)
		hammer.Rotation = angle
		setSeen(seen)
		setDip(dip)
	end)
end

function BadgeHammer.start(isOn: () -> boolean)
	local Client = script.Parent.Parent
	local Effects = require(script.Parent) :: any
	local SideButtons =
		require(Client:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("SideButtons")) :: any
	task.spawn(function()
		while true do
			task.wait(BadgeHammer.EVERY)
			if isOn() and not Effects.reducedMotion() then
				local button = SideButtons.find(BadgeHammer.WINDOW)
				local badge = if button then button:FindFirstChild("Badge") else nil
				if
					button
					and button.Visible
					and badge
					and badge:IsA("GuiObject")
					and BadgeHammer.wants(badge)
				then
					tap(badge)
				end
			end
		end
	end)
end

return BadgeHammer
