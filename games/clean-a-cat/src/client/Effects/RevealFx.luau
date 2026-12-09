--!strict
-- RevealFx: the pet reveal feels like a moment (switch revealFx, issue 1748; Derek, 2026-12-04: "have a better
-- finishing animation of getting a pet from a cat crate make it flashy"). When the roll stops (Moments.PetRollLanded,
-- the same word RollBurst hears) the world behind the window blurs and confetti falls over it.
--
--   blur      a BlurEffect in Lighting, made on this device only, eases up to BLUR over BLUR_IN, holds, and eases
--             away over BLUR_OUT; it blurs the 3D world only, never the windows, so the roll and its card stay sharp
--   confetti  small paper pieces in the game's colours fall from above the top edge, drifting side to side and
--             turning, and fade near the bottom; they fall over the roll's dimmed window (under it they were 60%
--             dark), small and quick, as the reference reveal's confetti does
--   card      while the crate window's reveal card shows (Gameplay's switch petCard: a GuiObject with the PetCard
--             attribute in PlayerGui.RewardPopLayer, up until "Nice!" or a tap) the blur holds, up to CARD_MAX seconds,
--             then eases away as usual
--   comfort   Reduced Motion or Less sparkle: the blur only, no confetti
--
-- A celebration only: it opens nothing, offers nothing and waits for nothing (rules 9 and 10). The centred reveal card
-- itself is the crate window's (Gameplay-Engineer). Client only and cosmetic; everything it makes is gone after
-- SECONDS, also when a second roll lands first (the newer reveal takes over).
--
--   RevealFx.blurAt(t) -> number                  pure: the blur's strength (0 to 1) at t seconds
--   RevealFx.piece(i, n, t) -> (x, y, turn, seen) pure: confetti piece i of n at t seconds: its place as a share of
--                                                 the screen (x across, y down), its turn in degrees, and 0 to 1 seen
--   RevealFx.count(tier) -> number                pure: confetti pieces for a device tier ("low" phones, "high")
--   RevealFx.play(card)                           plays it for the won card (a GuiObject in the roll's window)
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Effects = require(script.Parent)

local RevealFx = {}

RevealFx.FLAG = "revealFx"
RevealFx.BLUR = 14 -- BlurEffect Size at its strongest
RevealFx.BLUR_IN = 0.25
RevealFx.BLUR_HOLD = 1.1 -- the roll holds the card about 0.9 s; the blur stays a little longer
RevealFx.BLUR_OUT = 0.35
RevealFx.BLUR_END = RevealFx.BLUR_IN + RevealFx.BLUR_HOLD + RevealFx.BLUR_OUT
RevealFx.FALL = 1.5 -- seconds a piece takes from above the top to near the bottom
RevealFx.STAGGER = 0.35 -- pieces set off over this many seconds
RevealFx.SECONDS = math.max(RevealFx.BLUR_END, RevealFx.STAGGER + RevealFx.FALL)
RevealFx.CARD_LAYER = "RewardPopLayer"
RevealFx.CARD_ATTRIBUTE = "PetCard"
RevealFx.CARD_MAX = 20 -- seconds the blur may wait for the card to close
RevealFx.CARD_LOOK = 0.2 -- seconds between looks for the card
RevealFx.PIECES = table.freeze({ low = 22, high = 40 }) :: { [string]: number }
RevealFx.PIECE_PX = 12 -- a piece's long side, px (it is half as wide)
RevealFx.COLORS = table.freeze({
	Color3.fromHex("FFC94D"), -- gold
	Color3.fromHex("FF8FB8"), -- pink
	Color3.fromHex("8FD3FF"), -- sky
	Color3.fromHex("B79CFF"), -- lilac
	Color3.fromHex("9BE58F"), -- mint
}) :: { Color3 }
local NAME = "CleanACat_Fx_Reveal"

local function smooth(u: number): number
	local c = math.clamp(u, 0, 1)
	return c * c * (3 - 2 * c)
end

function RevealFx.blurAt(t: number): number
	if t < 0 or t >= RevealFx.BLUR_END then
		return 0
	end
	if t < RevealFx.BLUR_IN then
		return smooth(t / RevealFx.BLUR_IN)
	end
	local out = t - RevealFx.BLUR_IN - RevealFx.BLUR_HOLD
	if out <= 0 then
		return 1
	end
	return 1 - smooth(out / RevealFx.BLUR_OUT)
end

-- A fixed spread from the piece's number, so every reveal looks lively without random numbers in the maths.
local function spread(i: number, k: number): number
	local v = math.sin(i * 12.9898 + k * 78.233) * 43758.5453
	return v - math.floor(v)
end

function RevealFx.piece(i: number, n: number, t: number): (number, number, number, number)
	local startAt = RevealFx.STAGGER * (if n > 1 then (i - 1) / (n - 1) else 0)
	local u = (t - startAt) / RevealFx.FALL
	if u < 0 or u > 1 then
		return 0, -0.1, 0, 0
	end
	local x0 = 0.04 + 0.92 * spread(i, 1)
	local sway = 0.03 * math.sin((u * 3 + spread(i, 2)) * math.pi * 2)
	local y = -0.06 + 1.0 * (u * (0.7 + 0.3 * u)) -- a little faster as it falls
	local turn = (spread(i, 3) - 0.5) * 720 * u + spread(i, 4) * 360
	local seen = if u > 0.8 then 1 - (u - 0.8) / 0.2 else 1
	return x0 + sway, y, turn, seen
end

function RevealFx.count(tier: string): number
	return RevealFx.PIECES[tier] or RevealFx.PIECES.low
end

local current = 0 -- the newest reveal; an older one ends when a newer starts

function RevealFx.play(card: GuiObject)
	local player = Players.LocalPlayer
	local playerGui = if player then player:FindFirstChildOfClass("PlayerGui") else nil
	local rollGui = card:FindFirstAncestorOfClass("ScreenGui")
	current += 1
	local mine = current

	local blur = Instance.new("BlurEffect")
	blur.Name = NAME
	blur.Size = 0
	blur.Parent = Lighting

	local pieces: { Frame } = {}
	local gui: ScreenGui? = nil
	if playerGui and not Effects.lessSparkle() and not Effects.reducedMotion() then
		local made = Instance.new("ScreenGui")
		made.Name = NAME
		made.IgnoreGuiInset = true
		-- (issue 2275) the whole screen, under the notch too: a cover kept to the safe area leaves a bar at
		-- each side of a notch phone held sideways
		made.ScreenInsets = Enum.ScreenInsets.None
		made.ResetOnSpawn = false
		-- over the roll's window: its dim (0.4) would darken confetti drawn under it
		made.DisplayOrder = if rollGui then rollGui.DisplayOrder + 1 else 60
		local n = RevealFx.count(Effects.tier())
		for i = 1, n do
			local p = Instance.new("Frame")
			p.Name = "Piece"
			p.AnchorPoint = Vector2.new(0.5, 0.5)
			p.BorderSizePixel = 0
			p.BackgroundColor3 = RevealFx.COLORS[(i - 1) % #RevealFx.COLORS + 1]
			p.Size = UDim2.fromOffset(RevealFx.PIECE_PX, math.floor(RevealFx.PIECE_PX / 2))
			p.Position = UDim2.fromScale(0, -0.1)
			p.BackgroundTransparency = 1
			p.Parent = made
			table.insert(pieces, p)
		end
		made.Parent = playerGui
		gui = made
	end

	-- (petCard) whether the reveal card shows now
	local function cardShows(): boolean
		local layer = if playerGui then playerGui:FindFirstChild(RevealFx.CARD_LAYER) else nil
		if layer == nil then
			return false
		end
		for _, d in layer:GetDescendants() do
			if
				d:IsA("GuiObject")
				and d:GetAttribute(RevealFx.CARD_ATTRIBUTE) ~= nil
				and d.Visible
			then
				return true
			end
		end
		return false
	end

	local began = os.clock()
	local extra = 0 -- seconds the blur has held for the card
	local lookedAt = -math.huge
	local card = false
	local lastFrame = began
	local connection: RBXScriptConnection? = nil
	local function finish()
		if connection then
			connection:Disconnect()
			connection = nil
		end
		blur:Destroy()
		if gui then
			gui:Destroy()
		end
	end
	connection = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local t = now - began
		local dt = now - lastFrame
		lastFrame = now
		local blurT = t - extra
		if blurT >= RevealFx.BLUR_IN + RevealFx.BLUR_HOLD and extra < RevealFx.CARD_MAX then
			if now - lookedAt >= RevealFx.CARD_LOOK then
				lookedAt = now
				card = cardShows()
			end
			if card then
				extra += dt
				blurT = t - extra
			end
		end
		if (blurT >= RevealFx.BLUR_END and t >= RevealFx.SECONDS) or current ~= mine then
			finish()
			return
		end
		blur.Size = RevealFx.BLUR * RevealFx.blurAt(blurT)
		local n = #pieces
		for i, p in pieces do
			local x, y, turn, seen = RevealFx.piece(i, n, t)
			p.Position = UDim2.fromScale(x, y)
			p.Rotation = turn
			p.BackgroundTransparency = 1 - seen
		end
	end)
end

return RevealFx
