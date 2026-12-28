--!strict
-- LaunchFx: two small client effects Gameplay-Engineer asked for, each behind its own switch.
--
-- (switch tubLookFx, issue 1864) The tubs change material as the build menu's tub steps are bought (tin, wood,
-- porcelain, marble, gold). The server sets the Player attribute TubLook and rebuilds the wash tub in the new material.
-- After the owner's TubLook changes, the server swaps the wash tub for the new material right before the next cat comes.
-- Each tub that arrives in their plot from then on (within PENDING seconds) gives a soft dust puff at its base, a ring
-- of sparkles round its rim in the new look's colour and the build chime; the old tub, swapped out, gets nothing.
-- Reduced Motion: the sparkle over the middle only.
--
-- (switch hotelPetZ, issue 2001) A pet asleep in a hotel room (a model with the attribute HotelPet, the pet's id) has a
-- small "z z Z" rising over it, the cats' sleep look, until the model goes.
--
-- Client only and cosmetic.
--
--   LaunchFx.colourOf(look) -> Color3        pure: the sparkle colour for a tub look
--   LaunchFx.rim(i, count, radius) -> Vector3 pure: sparkle i's place round a rim, level, from its middle
--   LaunchFx.start(isOn)                      binds once; isOn(flag) reads a switch
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local LaunchFx = {}

LaunchFx.TUB_FLAG = "tubLookFx"
LaunchFx.PET_FLAG = "hotelPetZ"
LaunchFx.LOOK_ATTRIBUTE = "TubLook" -- on the Player: the tubs' material
LaunchFx.TUB_NAME = "CleanACat_Station_Tub"
LaunchFx.PET_ATTRIBUTE = "HotelPet" -- on a sleeping pet's model in a hotel room: the pet's id
LaunchFx.CREW_ATTRIBUTE = "HotelCrew" -- CrewPlayRules.CREW_ATTRIBUTE: an expedition pet at play, awake, so no Z
LaunchFx.PENDING = 600 -- seconds after a look change that a tub arriving in the plot still gets the puff
LaunchFx.AFTER = 2 -- seconds after the first new tub that others swapped with it still get theirs
LaunchFx.RIM = 6 -- sparkles round the rim
LaunchFx.Z_NAME = "CleanACat_PetZzz"
LaunchFx.Z_COUNT = 3
LaunchFx.Z_SECONDS = 2.4
LaunchFx.Z_RANGE = 60
LaunchFx.COLOURS = table.freeze({
	tin = Color3.fromRGB(205, 214, 224),
	wood = Color3.fromRGB(222, 170, 110),
	porcelain = Color3.fromRGB(255, 250, 240),
	marble = Color3.fromRGB(236, 230, 246),
	gold = Color3.fromRGB(255, 205, 70),
}) :: { [string]: Color3 }
LaunchFx.DEFAULT_COLOUR = Color3.fromRGB(255, 236, 150)

function LaunchFx.colourOf(look: unknown): Color3
	if type(look) == "string" then
		return LaunchFx.COLOURS[string.lower(look)] or LaunchFx.DEFAULT_COLOUR
	end
	return LaunchFx.DEFAULT_COLOUR
end

function LaunchFx.rim(i: number, count: number, radius: number): Vector3
	local angle = (i - 1) / math.max(count, 1) * 2 * math.pi
	return Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
end

local bound = false

function LaunchFx.start(isOn: (flag: string) -> boolean)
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
	local SpaLayout =
		require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SpaLayout")) :: any
	local LiveFlags =
		require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags")) :: any

	local BuildRules =
		require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BuildRules")) :: any

	-- the tubs ---------------------------------------------------------------------------------------------------
	local lookAt = -math.huge -- os.clock() of the last look change
	local puffed: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

	local function puff(tub: Model)
		if puffed[tub] then
			return
		end
		puffed[tub] = true
		-- the tubs swapped together arrive within moments: after the first, the wait for more ends AFTER seconds on
		lookAt = math.min(lookAt, os.clock() - LaunchFx.PENDING + LaunchFx.AFTER)
		local colour = LaunchFx.colourOf(player:GetAttribute(LaunchFx.LOOK_ATTRIBUTE))
		local box, size = tub:GetBoundingBox()
		local top = box.Position + Vector3.new(0, size.Y / 2 + 0.3, 0)
		Effects.burst("revealSparkle", top, colour)
		if not Effects.reducedMotion() then
			Effects.burst("roadDust", box.Position - Vector3.new(0, size.Y / 2 - 0.2, 0))
			local radius = math.max(size.X, size.Z) * 0.45
			for i = 1, LaunchFx.RIM do
				Effects.burst("revealSparkle", top + LaunchFx.rim(i, LaunchFx.RIM, radius), colour)
			end
		end
		pcall(function()
			Audio.play("buildDone")
		end)
	end

	local function ownTubs(): { Model }
		local out: { Model } = {}
		local slot = SpaLayout.slotOf(player)
		local plot = if slot then SpaLayout.plotModel(slot) else nil
		local where: Instance = plot or Workspace
		for _, d in where:GetDescendants() do
			if d.Name == LaunchFx.TUB_NAME and d:IsA("Model") then
				table.insert(out, d :: Model)
			end
		end
		return out
	end

	-- the tubs standing when the look changes are the old material: only those that arrive after it get the puff
	player:GetAttributeChangedSignal(LaunchFx.LOOK_ATTRIBUTE):Connect(function()
		if not isOn(LaunchFx.TUB_FLAG) or player:GetAttribute(LaunchFx.LOOK_ATTRIBUTE) == nil then
			return
		end
		if BuildRules.allNow(isOn) then
			return -- (buildInstant, issue 4733) the new tub has its own finish scene (BuildScene)
		end
		lookAt = os.clock()
		table.clear(puffed)
		for _, tub in ownTubs() do
			puffed[tub] = true
		end
	end)
	Workspace.DescendantAdded:Connect(function(d: Instance)
		if d.Name ~= LaunchFx.TUB_NAME or os.clock() - lookAt > LaunchFx.PENDING then
			return
		end
		task.defer(function()
			if d:IsA("Model") and d.Parent and isOn(LaunchFx.TUB_FLAG) then
				local slot = SpaLayout.slotOf(player)
				local plot = if slot then SpaLayout.plotModel(slot) else nil
				if plot == nil or d:IsDescendantOf(plot) then
					puff(d :: Model)
				end
			end
		end)
	end)

	-- the hotel pets' Z's ------------------------------------------------------------------------------------------
	local function anchorOf(model: Model): BasePart?
		local primary = model.PrimaryPart
		if primary then
			return primary
		end
		local found = model:FindFirstChildWhichIsA("BasePart", true)
		return if found then found :: BasePart else nil
	end

	local function addZ(model: Model)
		if model:FindFirstChild(LaunchFx.Z_NAME, true) or not isOn(LaunchFx.PET_FLAG) then
			return
		end
		local over = anchorOf(model)
		if over == nil then
			return
		end
		local _, size = model:GetBoundingBox()
		local gui = Instance.new("BillboardGui")
		gui.Name = LaunchFx.Z_NAME
		gui.Size = UDim2.fromOffset(54, 64)
		gui.StudsOffsetWorldSpace = Vector3.new(0.3, size.Y * 0.6 + 0.5, 0)
		gui.LightInfluence = 0
		gui.MaxDistance = LaunchFx.Z_RANGE
		gui.Adornee = over
		local still = Effects.reducedMotion()
		for i = 1, LaunchFx.Z_COUNT do
			local z = Instance.new("TextLabel")
			z.Name = "Z" .. i
			z.BackgroundTransparency = 1
			z.Text = if i == LaunchFx.Z_COUNT then "Z" else "z"
			z.Font = Enum.Font.FredokaOne
			z.TextColor3 = Color3.fromHex("FFFFFF")
			z.TextStrokeColor3 = Color3.fromHex("5B6B9A")
			z.TextStrokeTransparency = 0.2
			z.TextScaled = true
			z.Size = UDim2.fromScale(0.3, 0.3)
			z.Position = if still
				then UDim2.fromScale(0.1 + 0.22 * (i - 1), 0.62 - 0.26 * (i - 1))
				else UDim2.fromScale(0.1, 0.7)
			z.Parent = gui
			if not still then
				TweenService:Create(
					z,
					TweenInfo.new(
						LaunchFx.Z_SECONDS,
						Enum.EasingStyle.Sine,
						Enum.EasingDirection.Out,
						-1,
						false,
						(i - 1) * LaunchFx.Z_SECONDS / LaunchFx.Z_COUNT
					),
					{
						Position = UDim2.fromScale(0.6, 0),
						Size = UDim2.fromScale(0.42, 0.42),
						TextTransparency = 1,
						TextStrokeTransparency = 1,
					}
				):Play()
			end
		end
		gui.Parent = over
	end

	local function consider(d: Instance)
		if
			d:IsA("Model")
			and d:GetAttribute(LaunchFx.PET_ATTRIBUTE) ~= nil
			and d:GetAttribute(LaunchFx.CREW_ATTRIBUTE) ~= true
		then
			task.defer(addZ, d :: Model)
		end
	end
	Workspace.DescendantAdded:Connect(consider)
	for _, d in Workspace:GetDescendants() do
		consider(d)
	end
	-- the switch turning on later: draw the pets already asleep; off: take the Z's away
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. LaunchFx.PET_FLAG)
		:Connect(function()
			for _, d in Workspace:GetDescendants() do
				if isOn(LaunchFx.PET_FLAG) then
					consider(d)
				elseif d.Name == LaunchFx.Z_NAME and d:IsA("BillboardGui") then
					d:Destroy()
				end
			end
		end)
end

return LaunchFx
