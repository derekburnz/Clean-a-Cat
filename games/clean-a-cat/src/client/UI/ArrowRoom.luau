--!strict
-- ArrowRoom (switch arrowClear, issue 3884): what the yellow arrows share, so that one shows at a time and none
-- lies on a button or on words (ArrowClearRules has the rules). It draws nothing.
--
--   ArrowRoom.on()                      whether the switch is on
--   ArrowRoom.take(kind, showing)       `kind` (ArrowClearRules.ORDER) says whether its arrow shows now
--   ArrowRoom.free(kind)                whether it may: no arrow before it in the order shows. Always with the switch off
--   ArrowRoom.origin(layer)             a layer's top left corner in AbsolutePosition's own space
--   ArrowRoom.hud()                     every button and every piece of words the HUD shows now
--   ArrowRoom.pictures()                what words must keep off too and hud() leaves out: the coin pill with its picture
--                                       and the idle hint's card (UI/StuckPointer), each while it shows
--   ArrowRoom.around(target)            the same for the screen `target` is on, without the target and what holds it,
--                                       the target's own box with its words and pictures, and each of its words
--   ArrowRoom.pick(target, origin, screen, sizes, kept, fits, corners)   the side of `target` an arrow stands on (Pick), read
--                                       again every ArrowRoom.EVERY seconds: give it back what it gave last as `kept`. The
--                                       first of `sizes` with a clear place that `fits` (nil: any does), else the first
--                                       with a clear place, else the last. `corners`: also the target's corners
--   ArrowRoom.spot(pick, target, origin, wave)   the arrow's middle in its layer and its size there, `wave` (0 to 1) of
--                                       its nudge nearer than it rests; nil with no place for it
-- Zones are in AbsolutePosition's space (0 down is under Roblox's top bar). Reading them walks a screen's pieces, so
-- the callers keep what they get for ArrowRoom.EVERY seconds.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArrowClearRules = require(Shared:WaitForChild("ArrowClearRules"))
local LeadCalmRules = require(Shared:WaitForChild("LeadCalmRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local ArrowRoom = {}

ArrowRoom.EVERY = 0.5 -- seconds a caller keeps the zones it read

local HUD_LAYERS = { "HUD", "TopPills", "TakeBar" } -- the ScreenGuis that make up the HUD
-- the HUD's paid offers, whose words may be only a name ("Starter"): everything in one is one paid zone
local PAID = {
	StarterAd = true,
	StarterStack = true,
	Offers = true,
	Starter = true,
	CoinBoost = true,
} :: { [string]: boolean }
local BIG = 0.4 -- of the screen both ways: a button this big is a cover that catches taps, not a thing to keep off

type Zone = ArrowClearRules.Zone
type Box = { min: Vector2, max: Vector2 }

-- How big an arrow is, the room it keeps to its target and how far it nudges toward it (px)
export type Size = { box: number, gap: number, nudge: number }

-- The side picked for a target, kept until the screen is read again
export type Pick = {
	side: ArrowClearRules.Side?,
	size: Size,
	share: number, -- of the size's box
	lift: number, -- and how far over its middle it then stands, clear of the caption
	clear: boolean, -- it stands beside its target and covers nothing
	lean: number, -- how far it leans in over the target, walled in on every side
	before: Vector2, -- how far the target's words reach past its own box, up and left
	after: Vector2, -- and down and right
	zones: { Zone }, -- what it keeps clear of, in the arrow's layer
	readAt: number,
}

local showing: { [string]: boolean } = {}

function ArrowRoom.on(): boolean
	return LiveFlags.isOn(ArrowClearRules.FLAG)
end

function ArrowRoom.take(kind: string, on: boolean)
	showing[kind] = on
end

function ArrowRoom.free(kind: string): boolean
	return not ArrowRoom.on() or ArrowClearRules.free(kind, showing)
end

function ArrowRoom.origin(layer: ScreenGui): Vector2
	local full = layer:FindFirstChild("Full")
	if full == nil then
		local made = Instance.new("Frame")
		made.Name = "Full"
		made.BackgroundTransparency = 1
		made.Size = UDim2.fromScale(1, 1)
		made.Active = false
		made.Parent = layer
		return made.AbsolutePosition
	end
	return (full :: Frame).AbsolutePosition
end

local function grow(zone: Zone, box: Box)
	zone.min = ArrowClearRules.low(zone.min, box.min)
	zone.max = ArrowClearRules.high(zone.max, box.max)
end

-- Adds the zones of everything shown under `node` to `out`. `clip`: the part of the screen it can show in. `inside`: the
-- button that holds it, whose zone its words and pictures belong to. `target` goes to its own zone, `own`.
local function read(
	node: Instance,
	clip: Box?,
	inside: Zone?,
	screen: Vector2,
	out: { Zone },
	target: GuiObject?,
	own: Zone?,
	mine: { Zone }?
)
	for _, child in node:GetChildren() do
		if not child:IsA("GuiObject") then
			if child:IsA("Folder") then
				read(child, clip, inside, screen, out, target, own, mine)
			end
			continue
		end
		local piece = child :: GuiObject
		if not piece.Visible then
			continue
		end
		if piece:IsA("CanvasGroup") and (piece :: CanvasGroup).GroupTransparency >= 1 then
			continue
		end
		local size = piece.AbsoluteSize
		local box: Box = { min = piece.AbsolutePosition, max = piece.AbsolutePosition + size }
		if clip then
			box = {
				min = ArrowClearRules.high(box.min, clip.min),
				max = ArrowClearRules.low(box.max, clip.max),
			}
		end
		local seen = box.max.X > box.min.X and box.max.Y > box.min.Y
		local holds = inside
		if piece == target then
			holds = own
		elseif piece:IsA("GuiButton") and seen then
			if not (size.X > screen.X * BIG and size.Y > screen.Y * BIG) then
				-- a button on a paid offer counts as paid itself (its "i" sits on the price's card)
				local zone: Zone = {
					min = box.min,
					max = box.max,
					paid = inside ~= nil and inside ~= own and inside.paid,
				}
				table.insert(out, zone)
				holds = zone
			end
		end
		if PAID[piece.Name] and piece ~= target and (seen or #piece:GetChildren() > 0) then
			local zone: Zone = { min = box.min, max = box.max, paid = true }
			table.insert(out, zone)
			holds = zone
		end
		if seen then
			local words = if piece:IsA("TextLabel")
				then (piece :: TextLabel).Text
				elseif piece:IsA("TextButton") then (piece :: TextButton).Text
				else ""
			if words ~= "" then
				if holds and holds == own and mine then
					table.insert(mine, { min = box.min, max = box.max, paid = false })
				end
				if holds then
					grow(holds, box)
					holds.paid = holds.paid or ArrowClearRules.isPrice(words)
				else
					table.insert(out, {
						min = box.min,
						max = box.max,
						paid = ArrowClearRules.isPrice(words),
					})
				end
			elseif holds and piece:IsA("ImageLabel") then
				grow(holds, box)
			end
		end
		local within = clip
		if piece.ClipsDescendants or piece:IsA("ScrollingFrame") then
			within = box
		end
		read(piece, within, holds, screen, out, target, own, mine)
	end
end

function ArrowRoom.hud(): { Zone }
	local out: { Zone } = {}
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui then
		for _, name in HUD_LAYERS do
			local layer = playerGui:FindFirstChild(name)
			if layer and layer:IsA("ScreenGui") and layer.Enabled then
				read(layer, nil, nil, layer.AbsoluteSize, out)
			end
		end
	end
	return out
end

-- Whether `piece` and everything it sits in is shown.
local function isShown(piece: GuiObject): boolean
	local at: Instance? = piece
	while at do
		if at:IsA("GuiObject") and not (at :: GuiObject).Visible then
			return false
		elseif at:IsA("ScreenGui") then
			return (at :: ScreenGui).Enabled
		end
		at = at.Parent
	end
	return false
end

function ArrowRoom.pictures(): { Zone }
	local out: { Zone } = {}
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return out
	end
	local hud = playerGui:FindFirstChild("HUD")
	local coin = if hud then hud:FindFirstChild("CoinIcon", true) else nil
	local idle = playerGui:FindFirstChild("StuckPointer")
	local card = if idle then idle:FindFirstChild("Card") else nil
	for _, piece in { if coin then coin.Parent else nil, card } :: { Instance? } do
		if piece and piece:IsA("GuiObject") and isShown(piece :: GuiObject) then
			local box = piece :: GuiObject
			table.insert(out, {
				min = box.AbsolutePosition,
				max = box.AbsolutePosition + box.AbsoluteSize,
				paid = false,
			})
		end
	end
	return out
end

function ArrowRoom.around(target: GuiObject): ({ Zone }, Zone, { Zone })
	local own: Zone = {
		min = target.AbsolutePosition,
		max = target.AbsolutePosition + target.AbsoluteSize,
		paid = false,
	}
	local all: { Zone } = {}
	local mine: { Zone } = {}
	local layer = target:FindFirstAncestorWhichIsA("ScreenGui")
	if layer then
		read(layer, nil, nil, layer.AbsoluteSize, all, target, own, mine)
		if table.find(HUD_LAYERS, layer.Name) then
			for _, name in HUD_LAYERS do
				local other = if name ~= layer.Name and layer.Parent
					then layer.Parent:FindFirstChild(name)
					else nil
				if other and other:IsA("ScreenGui") and other.Enabled then
					read(other, nil, nil, other.AbsoluteSize, all)
				end
			end
			-- Roblox's own icons at the top left, in the bar over the HUD's space
			local free = GuiService.TopbarInset
			if free.Min.X > 0 then
				table.insert(all, {
					min = Vector2.new(0, -GuiService:GetGuiInset().Y),
					max = Vector2.new(free.Min.X, 0),
					paid = false,
				})
			end
		end
	end
	-- a card that is a button itself and holds the target is not in the arrow's way
	local out: { Zone } = {}
	local at, size = target.AbsolutePosition, target.AbsoluteSize
	for _, zone in all do
		local holds = zone.min.X <= at.X
			and zone.min.Y <= at.Y
			and zone.max.X >= at.X + size.X
			and zone.max.Y >= at.Y + size.Y
		if not holds then
			table.insert(out, zone)
		end
	end
	return out, own, mine
end

function ArrowRoom.pick(
	target: GuiObject,
	origin: Vector2,
	screen: Vector2,
	sizes: { Size },
	kept: Pick?,
	fits: ((pick: Pick) -> boolean)?,
	corners: boolean?
): Pick
	local now = os.clock()
	if kept and now - kept.readAt < ArrowRoom.EVERY then
		return kept
	end
	local at, size = target.AbsolutePosition - origin, target.AbsoluteSize
	local zones, own, words = ArrowRoom.around(target)
	if corners and LiveFlags.isOn(LeadCalmRules.FLAG) then
		for _, picture in ArrowRoom.pictures() do
			table.insert(zones, picture)
		end
	end
	for _, list in { zones, words } do
		for _, zone in list do
			zone.min -= origin
			zone.max -= origin
		end
	end
	local min, max = own.min - origin, own.max - origin
	local first: ArrowClearRules.Side = if kept and kept.side
		then kept.side
		elseif at.X + size.X / 2 > screen.X / 2 then "left"
		else "right"
	local clear: Pick? = nil
	local last: Pick? = nil
	for _, try in sizes do
		local side, share, lean, lift, covered = ArrowClearRules.side(
			min,
			max,
			screen,
			try.box,
			try.gap + try.nudge,
			zones,
			first,
			words,
			corners
		)
		local pick: Pick = {
			side = side,
			size = try,
			share = share,
			clear = side ~= nil and lean == 0 and covered == 0,
			lean = lean,
			lift = lift,
			before = at - min,
			after = max - (at + size),
			zones = zones,
			readAt = now,
		}
		last = pick
		if side and covered == 0 then
			if fits == nil or fits(pick) then
				return pick
			end
			clear = clear or pick
		end
	end
	return (clear or last) :: Pick
end

function ArrowRoom.spot(
	pick: Pick,
	target: GuiObject,
	origin: Vector2,
	wave: number
): (Vector2?, number)
	local side = pick.side
	if side == nil then
		return nil, 0
	end
	local at, size = target.AbsolutePosition - origin, target.AbsoluteSize
	local min, max = at - pick.before, at + size + pick.after
	local drawn = pick.size.box * pick.share
	local off = pick.size.gap + pick.size.nudge * (1 - wave) - pick.lean + drawn / 2
	local spot = (min + max) / 2
		- Vector2.new(0, pick.lift)
		+ ArrowClearRules.edge(side, (max - min) / 2)
		+ ArrowClearRules.AWAY[side] * off
	return spot, drawn
end

return ArrowRoom
