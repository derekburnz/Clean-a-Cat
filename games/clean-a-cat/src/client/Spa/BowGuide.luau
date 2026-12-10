--!strict
-- BowGuide: makes the bow step obvious (switch bowGuide, issue 1243). Derek, 2026-11-29: "for the bow step it should be
-- better show indicator of what to do / a yellow outline of where it should be placed and should only show your
-- current starter bow until its upgraded then it changes what you have available should be obvious it appeared".
--
-- With the switch on, ScrubController shows one bow button (the middle one, in the player's best tier) instead of
-- three colours, and a see-through copy of that bow sits on the cat's head with a pulsing yellow outline: the spot it
-- goes. The outline glows brighter while a held bow is over the cat, and goes when the bow is worn. The first bow
-- step after a bow upgrade pops the new bow in with a sparkle and a "New bow!" tag over it. Client only, cosmetic.
--
--   BowGuide.on() -> boolean
--   BowGuide.ONLY = 2                           the one bow button shown (SpaRules.BOWS index: the middle one)
--   BowGuide.SAY                                the step's words while the switch is on (UI/HUD)
--   BowGuide.look(bowId) -> string              the bow id the player's best tier shows (BowRules.lookId)
--   BowGuide.show(cat, bowId, scale)            the yellow ghost on the cat's head
--   BowGuide.follow(ray)                        brighter while the held bow's pointer passes near the ghost
--   BowGuide.hide(cat)                          takes the ghost off
--   BowGuide.announce(button) -> boolean        "New bow!" over `button` when the best tier rose since the last
--                                               bow step this session (never on the first); true when it did
--   BowGuide.isNew(last, now) -> boolean        pure: whether tier `now` is past tier `last`
--
-- (switch bowPop, issue 1764, Derek: the tag "hovers with the bow as it moves and doesn't look good") announce shows
-- no tag on the button: it sparkles there and arms Effects/BowPop, which pops NEW BOW over the cat once the bow is on.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BowRules = require(Shared:WaitForChild("BowRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local BowFit = require(script.Parent:WaitForChild("BowFit"))
local BowPop = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("BowPop"))
local Effects = require(script.Parent.Parent:WaitForChild("Effects"))

local BowGuide = {}

BowGuide.FLAG = "bowGuide"
BowGuide.ONLY = 2
BowGuide.SAY = "Drag the bow to the yellow outline"
local GHOST = "BowGhost"
local YELLOW = Color3.fromRGB(255, 214, 51)
local GHOST_SEEN = 0.65 -- the ghost's parts' transparency
local PULSE = 1.1 -- seconds a pulse takes
local TAG_SECONDS = 3

local lastTier: string? = nil -- the best tier at the last bow step this session
local glow: Highlight? = nil
local pulse: RBXScriptConnection? = nil
local over = false

function BowGuide.on(): boolean
	return LiveFlags.isOn(BowGuide.FLAG)
end

function BowGuide.isNew(last: string?, now: string?): boolean
	return BowRules.rose(last, now)
end

local function bestTier(): string
	return BowRules.clean(Players.LocalPlayer:GetAttribute(BowRules.ATTRIBUTE)) or BowRules.FIRST
end

function BowGuide.look(bowId: string): string
	if LiveFlags.isOn(BowRules.FLAG) then
		return BowRules.lookId(bowId, bestTier())
	end
	return bowId
end

function BowGuide.hide(cat: Model)
	if pulse then
		pulse:Disconnect()
		pulse = nil
	end
	glow = nil
	over = false
	local old = cat:FindFirstChild(GHOST, true)
	while old do
		old:Destroy()
		old = cat:FindFirstChild(GHOST, true)
	end
end

-- (bowTableSeen, issue 1868) Where the yellow outline sits on `cat`: the middle of the ghost bow, or nil while none
-- shows. The drag hint ends there, on the spot the bow really goes.
function BowGuide.spot(cat: Model): Vector3?
	local ghost = cat:FindFirstChild(GHOST, true)
	if ghost and ghost:IsA("Model") then
		local box = (ghost :: Model):GetBoundingBox()
		return box.Position
	elseif ghost and ghost:IsA("BasePart") then
		return (ghost :: BasePart).Position
	end
	return nil
end

function BowGuide.show(cat: Model, bowId: string, scale: number)
	BowGuide.hide(cat)
	-- BowFit puts the bow where it will sit; the worn bow it would replace is put back after. (bowAtRest) The whole
	-- swap runs with the cat as built, so the copy of the worn bow goes back on the slot too.
	local ghost: Model? = nil
	BowFit.atRest(cat, function()
		local worn = cat:FindFirstChild("WornBow", true)
		local keep = if worn then worn:Clone() else nil
		local keepParent = if worn then worn.Parent else nil
		local look = BowGuide.look(bowId)
		ghost = BowFit.wear(cat, look, scale)
		if ghost == nil and look ~= bowId then
			ghost = BowFit.wear(cat, bowId, scale)
		end
		if keep and keepParent then
			keep.Parent = keepParent
		end
	end)
	if ghost == nil then
		return
	end
	ghost.Name = GHOST
	for _, piece in ghost:GetDescendants() do
		if piece:IsA("BasePart") then
			local part = piece :: BasePart
			if part.Transparency < 1 then
				part.Transparency = math.max(part.Transparency, GHOST_SEEN)
			end
		elseif piece:IsA("Decal") then
			local decal = piece :: Decal
			decal.Transparency = math.max(decal.Transparency, GHOST_SEEN)
		end
	end
	local light = Instance.new("Highlight")
	light.Name = "Outline"
	light.FillColor = YELLOW
	light.OutlineColor = YELLOW
	light.FillTransparency = 0.75
	light.OutlineTransparency = 0
	light.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	light.Adornee = ghost
	light.Parent = ghost
	glow = light
	-- (hintsToggle) the ghost and its outline go with Hints off
	local Hints = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Hints"))
	Hints.mark(ghost)
	Hints.mark(light)
	local started = os.clock()
	pulse = RunService.RenderStepped:Connect(function()
		local g = glow
		if g == nil or g.Parent == nil then
			return
		end
		local wave = (math.sin((os.clock() - started) * 2 * math.pi / PULSE) + 1) / 2
		g.FillTransparency = if over then 0.35 else 0.6 + 0.3 * wave
		g.OutlineTransparency = if over then 0 else 0.35 * wave
	end)
end

local NEAR = 2.2 -- studs from the ghost's middle along the pointer's ray that count as over it

function BowGuide.follow(ray: Ray)
	local g = glow
	local ghost = if g then g.Adornee else nil
	if ghost == nil or not ghost:IsA("Model") then
		over = false
		return
	end
	local centre = (ghost :: Model):GetPivot().Position
	local along = math.max(0, (centre - ray.Origin):Dot(ray.Direction.Unit))
	over = (ray.Origin + ray.Direction.Unit * along - centre).Magnitude <= NEAR
end

function BowGuide.announce(button: BasePart): boolean
	local now = bestTier()
	local fresh = BowGuide.isNew(lastTier, now)
	lastTier = now
	if not fresh then
		return false
	end
	Effects.burst("revealSparkle", button.Position)
	if LiveFlags.isOn(BowPop.FLAG) then
		BowPop.arm()
		return true
	end
	local tag = Instance.new("BillboardGui")
	tag.Name = "NewBow"
	tag.Size = UDim2.fromOffset(150, 44)
	tag.StudsOffsetWorldSpace = Vector3.new(0, button.Size.Y * 0.5 + 1.4, 0)
	tag.AlwaysOnTop = true
	tag.Adornee = button
	local words = Instance.new("TextLabel")
	words.Size = UDim2.fromScale(1, 1)
	words.BackgroundColor3 = YELLOW
	words.TextColor3 = Color3.fromRGB(60, 35, 80)
	words.Font = Enum.Font.FredokaOne
	words.TextScaled = true
	words.Text = "New bow!"
	words.Parent = tag
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = words
	local size = Instance.new("UIScale")
	size.Scale = 0.4
	size.Parent = words
	tag.Parent = button
	local started = os.clock()
	local grow: RBXScriptConnection
	grow = RunService.RenderStepped:Connect(function()
		local t = os.clock() - started
		-- grows past full and settles, like the HUD's pops
		size.Scale = if t < 0.15
			then 0.4 + (1.15 - 0.4) * t / 0.15
			elseif t < 0.3 then 1.15 - 0.15 * (t - 0.15) / 0.15
			else 1
		if t >= 0.3 then
			grow:Disconnect()
		end
	end)
	task.delay(TAG_SECONDS, function()
		tag:Destroy()
	end)
	return true
end

return BowGuide
