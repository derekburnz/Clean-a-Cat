--!strict
-- JarController: the player's own tip jar (JarRules, issue 517). It shows the prompt "Collect tips, 90 coins" while
-- the server's Player attribute JarCoins says coins are waiting; a tap asks the server (RequestCollectJar), which
-- checks and pays. Nothing opens by itself. Behind the LiveFlags switch tipJar.
--
-- (switch jarFill, issue 1870, Derek 2026-12-06: "remove the collect the tips pop up and players can just do that
-- whenever the jar is full with a little bar above it") With it on there is no prompt for touch or mouse: a small
-- bar over the jar shows how full it is (the Player attribute JarFill, Spa/JarBar), the jar's own coins rise with
-- it, and a tap or click on the full jar collects. A gamepad has no tap, so it keeps the prompt, only on a full
-- jar. What the server paid (JarCollected) pops as "+N" over the jar, and Moments.JarCollected tells effects and
-- sound.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local JarRules = require(Shared:WaitForChild("JarRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Moments = require(Shared:WaitForChild("Moments"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local Client = script.Parent.Parent
local Comfort = require(Client:WaitForChild("UI"):WaitForChild("Comfort"))
local HelperPopup = require(Client:WaitForChild("UI"):WaitForChild("HelperPopup"))
local JarBar = require(Client:WaitForChild("Spa"):WaitForChild("JarBar"))

local ANCHOR_NAME = "CleanACat_TipJarPrompt"
local ANCHOR_HEIGHT = 1 -- studs over the jar's spot
local HIT_NAME = "CleanACat_TipJarHit"
local HIT_SIZE = Vector3.new(2.6, 2.6, 2.6) -- studs: the tap's box round the jar, when its model is not there
local HIT_GROW = Vector3.new(0.6, 0.6, 0.6) -- studs added round the jar's model, for a small finger
local CLICK_REACH = 14 -- studs; under JarRules.SERVER_REACH, the server's own check

local JarController = {}

local anchor: BasePart? = nil
local prompt: ProximityPrompt? = nil
local hit: BasePart? = nil
-- Where the bar floats and the tap's box stands, measured once for each placing of the plot and kept: a full jar's
-- wobble (Motion-FX, switch jarFullFx) tilts the jar's model on this device, and the bar and the box must not rock
-- with it.
local pinned: { top: Vector3, frame: CFrame, size: Vector3 }? = nil

local function fillOn(): boolean
	return LiveFlags.isOn(JarRules.FLAG) and LiveFlags.isOn(JarRules.FILL_FLAG)
end

-- How full the jar is by the server's word, 0 to 1.
local function share(): number
	local value = Players.LocalPlayer:GetAttribute(JarRules.FILL_ATTRIBUTE)
	return if type(value) == "number" and value == value then math.clamp(value, 0, 1) else 0
end

local function ask()
	Remotes.event("RequestCollectJar"):FireServer()
end

-- The bar's place and the tap's box: over the jar's model on the plot, or its spot in the placeholder room.
local function pin(): { top: Vector3, frame: CFrame, size: Vector3 }
	local kept = pinned
	if kept then
		return kept
	end
	local jar = SpaLayout.prop("TipJar")
	local spot = SpaLayout.spot("SpotTipJar")
	local frame, size = spot * CFrame.new(0, ANCHOR_HEIGHT, 0), HIT_SIZE
	if jar then
		local box, extents = jar:GetBoundingBox()
		-- upright whatever the jar's tilt is this frame, and over the jar's spot (the model can be a frame behind)
		frame, size =
			CFrame.new(spot.Position.X, box.Position.Y, spot.Position.Z), extents + HIT_GROW
	end
	-- (issue 1870) the box rises over the jar, clear of the counter's front and lip, so a tap from the lobby side
	-- reaches it (JarRules.tapBox)
	local middle, grown = JarRules.tapBox(frame.Position, size)
	frame, size = CFrame.new(middle), grown
	local made = { top = JarBar.top(), frame = frame, size = size }
	pinned = made
	return made
end

local function placeHit()
	local box = hit
	if box then
		local at = pin()
		box.Size = at.size
		box.CFrame = at.frame
	end
end

local function makeHit()
	local box = Instance.new("Part")
	box.Name = HIT_NAME
	box.Anchored = true
	box.CanCollide = false
	box.CanTouch = false
	box.CanQuery = true -- the ClickDetector needs the box to catch the tap
	box.Transparency = 1
	box.CastShadow = false
	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = CLICK_REACH
	click.MouseClick:Connect(function()
		-- only a full jar pays (the server checks again); a tap on a filling jar does nothing
		if fillOn() and share() >= 1 then
			ask()
		end
	end)
	click.Parent = box
	hit = box
	placeHit()
	box.Parent = Workspace
end

local function refresh()
	local on = LiveFlags.isOn(JarRules.FLAG)
	local filling = fillOn()
	if on and anchor == nil then
		local part = Instance.new("Part")
		part.Name = ANCHOR_NAME
		part.Size = Vector3.new(1, 1, 1)
		part.Transparency = 1
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CFrame = SpaLayout.spot("SpotTipJar") * CFrame.new(0, ANCHOR_HEIGHT, 0)
		local made = Instance.new("ProximityPrompt")
		made.ActionText = "Collect tips"
		made.HoldDuration = 0
		made.MaxActivationDistance = JarRules.PROMPT_REACH
		made.RequiresLineOfSight = false
		made.Enabled = false
		made.Parent = part
		made.Triggered:Connect(ask)
		part.Parent = Workspace
		anchor = part
		prompt = made
	elseif not on and anchor then
		(anchor :: BasePart):Destroy()
		anchor = nil
		prompt = nil
	end
	if filling and hit == nil then
		makeHit()
	elseif not filling and hit then
		(hit :: BasePart):Destroy()
		hit = nil
		JarBar.clear()
	end
	local full = share()
	if filling then
		JarBar.place(pin().top)
		JarBar.set(full)
		JarBar.fillJar(full)
	end
	local current = prompt
	if current then
		local coins = Players.LocalPlayer:GetAttribute(JarRules.ATTRIBUTE)
		local waiting = type(coins) == "number" and coins > 0
		current.Enabled = if filling
			then waiting and full >= 1 and Comfort.input() == Enum.PreferredInput.Gamepad
			else waiting
		current.ObjectText = if type(coins) == "number" then `{coins} coins` else ""
	end
end

function JarController.Init(_controllers: { [string]: any }) end

function JarController.Start()
	for _, key in { JarRules.FLAG, JarRules.FILL_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. key)
			:Connect(refresh)
	end
	Players.LocalPlayer:GetAttributeChangedSignal(JarRules.ATTRIBUTE):Connect(refresh)
	Players.LocalPlayer:GetAttributeChangedSignal(JarRules.FILL_ATTRIBUTE):Connect(refresh)
	Comfort.onInputChanged(function()
		refresh()
	end)
	-- the plot placed or taken away: the prompt, the tap's box and the bar move with the jar
	SpaLayout.changed(function()
		local part = anchor
		if part then
			part.CFrame = SpaLayout.spot("SpotTipJar") * CFrame.new(0, ANCHOR_HEIGHT, 0)
		end
		pinned = nil -- the jar stands somewhere else now: measure again
		placeHit()
		refresh()
	end)
	Remotes.event("JarCollected").OnClientEvent
		:Connect(function(rawCoins: unknown, rawBonus: unknown)
			if type(rawCoins) ~= "number" or rawCoins ~= rawCoins or rawCoins <= 0 then
				return
			end
			local top = pin().top
			HelperPopup.show(top, math.floor(rawCoins), true)
			Moments.JarCollected:Fire(top, type(rawBonus) == "number" and rawBonus > 0)
		end)
	refresh()
end

return JarController
