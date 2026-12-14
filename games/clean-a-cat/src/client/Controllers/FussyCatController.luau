--!strict
-- FussyCatController: now and then a cat gets fussy mid-wash and one tap calms it (switch fussyCat, issue 3095; the
-- rule is FussyRules). Right after the mud is gone (Moments.CatClean) the wash may roll a fussy cat: it squirms
-- (CatMotion's shake, again and again) and a heart bobs over it. A clear tap or click on the cat or its heart (not a
-- brush stroke: FussyRules.isTap), or the gamepad's A, calms it: a happy wiggle (CatMotion's wiggle) and the heart
-- pops away. Only a look on this device: nothing goes to the server, the wash never pauses and every step works
-- while the cat squirms, so it can never fail and pay and stars stay the same. The fussiness also ends by itself
-- when the wash ends. With the switch off nothing is connected but the switch's own attribute signal.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FussyRules = require(Shared:WaitForChild("FussyRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Moments = require(Shared:WaitForChild("Moments"))
local Trove = require(Shared:WaitForChild("Vendor"):WaitForChild("Trove"))

local CatMotion = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("CatMotion"))
local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
local Icons =
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))

local HEART_NAME = "CleanACat_FussyHeart"
local HEART_STUDS = 1.4 -- the heart's side in studs, so it keeps its size to the cat at any zoom
local BOB = TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
local POP = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

type Scrub = { stage: () -> string? }

local FussyCatController = {}

local player = Players.LocalPlayer
local scrub: Scrub? = nil
local trove: any = nil -- the switch's connections, while it is on
local fuss: any = nil -- the fussy moment's own connections and heart, while a cat is fussy
local lastFussy = false -- the last wash's cat was fussy: never two in a row

local function stillWashing(cat: Model): boolean
	local s = scrub
	return cat:IsDescendantOf(workspace) and s ~= nil and FussyRules.underWay(s.stage())
end

local function heartOver(cat: Model): (BillboardGui, Frame)
	local gui = Instance.new("BillboardGui")
	gui.Name = HEART_NAME
	local body: Instance = cat.PrimaryPart or cat
	gui.Adornee = body
	gui.Size = UDim2.fromScale(HEART_STUDS, HEART_STUDS)
	gui.StudsOffsetWorldSpace = Vector3.new(0, FussyRules.HEART_UP, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(0.9, 0.9)
	holder.Parent = gui
	Icons.draw("Heart", holder)
	gui.Parent = player:WaitForChild("PlayerGui")
	return gui, holder
end

-- Whether the screen point `at` (GUI space, as InputObject.Position) is on the cat.
local function onCat(cat: Model, at: Vector2): boolean
	local camera = workspace.CurrentCamera
	if camera == nil then
		return false
	end
	local ray = camera:ScreenPointToRay(at.X, at.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { cat }
	return workspace:Raycast(ray.Origin, ray.Direction * 500, params) ~= nil
end

-- Whether `at` is on the heart, with a little slack round it for small fingers.
local function onHeart(holder: Frame, at: Vector2): boolean
	local slack = FussyRules.HEART_SLACK
	local low = holder.AbsolutePosition - Vector2.new(slack, slack)
	local high = holder.AbsolutePosition + holder.AbsoluteSize + Vector2.new(slack, slack)
	return at.X >= low.X and at.Y >= low.Y and at.X <= high.X and at.Y <= high.Y
end

-- Ends the fussy moment; `calmed` when the player's tap did it (a wiggle and the heart pops), else it just goes.
local function settle(cat: Model, calmed: boolean)
	local f = fuss
	if f == nil then
		return
	end
	fuss = nil
	local gui = f.gui :: BillboardGui
	local holder = f.holder :: Frame
	f.trove:Destroy()
	if not calmed or not cat:IsDescendantOf(workspace) then
		gui:Destroy()
		return
	end
	CatMotion.wiggle(cat)
	local pop = TweenService:Create(holder, POP, { Size = UDim2.fromScale(1.5, 1.5) })
	pop.Completed:Connect(function()
		gui:Destroy()
	end)
	local icon = holder:FindFirstChild("Icon")
	if icon and icon:IsA("ImageLabel") then
		TweenService:Create(icon, POP, { ImageTransparency = 1 }):Play()
	elseif icon and icon:IsA("TextLabel") then
		TweenService:Create(icon, POP, { TextTransparency = 1 }):Play()
	end
	pop:Play()
end

local function beFussy(cat: Model)
	-- the switch may have gone off during FussyRules.DELAY (Review-QA on PR 3096, issue 3108)
	if trove == nil or not LiveFlags.isOn(FussyRules.FLAG) then
		return
	end
	if fuss ~= nil or not stillWashing(cat) then
		return
	end
	local t = Trove.new()
	local gui, holder = heartOver(cat)
	t:Add(gui)
	fuss = { trove = t, gui = gui, holder = holder }
	if not Comfort.reducedMotion() then
		local bob = TweenService:Create(holder, BOB, { Position = UDim2.fromScale(0.5, 0.35) })
		bob:Play()
		t:Add(function()
			bob:Cancel()
		end)
	end
	local presses: { [InputObject]: { at: Vector2, since: number } } = {}
	t:Connect(UserInputService.InputBegan, function(input: InputObject)
		if FussyRules.button(input.KeyCode.Name) then
			settle(cat, true)
		elseif FussyRules.pointer(input.UserInputType.Name) then
			presses[input] =
				{ at = Vector2.new(input.Position.X, input.Position.Y), since = os.clock() }
		end
	end)
	t:Connect(UserInputService.InputEnded, function(input: InputObject)
		local press = presses[input]
		if press == nil then
			return
		end
		presses[input] = nil
		local at = Vector2.new(input.Position.X, input.Position.Y)
		if
			FussyRules.isTap(os.clock() - press.since, (at - press.at).Magnitude)
			and (onHeart(holder, press.at) or onCat(cat, press.at))
		then
			settle(cat, true)
		end
	end)
	-- not on the trove: settle runs from inside this loop too, and a thread cannot cancel itself
	task.spawn(function()
		while fuss ~= nil and fuss.trove == t do
			if not stillWashing(cat) then
				settle(cat, false)
				return
			end
			CatMotion.shake(cat)
			task.wait(FussyRules.SQUIRM_GAP)
		end
	end)
end

local function onClean(cat: Model)
	local roll = math.random()
	local fussy = FussyRules.fussy(
		LiveFlags.isOn(FussyRules.FLAG),
		player:GetAttribute(FussyRules.VISITS_ATTRIBUTE),
		lastFussy,
		roll
	)
	lastFussy = fussy
	if fussy then
		task.delay(FussyRules.DELAY, beFussy, cat)
	end
end

local function refresh()
	local on = LiveFlags.isOn(FussyRules.FLAG)
	if on and trove == nil then
		trove = Trove.new()
		trove:Connect(Moments.CatClean, onClean)
	elseif not on and trove ~= nil then
		trove:Destroy()
		trove = nil
		local f = fuss
		if f then
			fuss = nil
			f.trove:Destroy()
		end
	end
end

function FussyCatController.Init(controllers: { [string]: any })
	scrub = controllers.ScrubController
end

function FussyCatController.Start()
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FussyRules.FLAG)
		:Connect(refresh)
	refresh()
end

return FussyCatController
