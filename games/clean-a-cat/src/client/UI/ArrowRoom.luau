--!strict
-- ArrowRoom (switch arrowClear, issue 3884): what the yellow arrows share, so that one shows at a time and none
-- lies on a button or on words (ArrowClearRules has the rules). It draws nothing.
--
--   ArrowRoom.on()                      whether the switch is on
--   ArrowRoom.take(kind, showing)       `kind` (ArrowClearRules.ORDER) says whether its arrow shows now
--   ArrowRoom.free(kind)                whether it may: no arrow before it in the order shows. Always with the switch off
--   ArrowRoom.origin(layer)             a layer's top left corner in AbsolutePosition's own space
--   ArrowRoom.hud()                     every button and every piece of words the HUD shows now
--   ArrowRoom.around(target)            the same for the screen `target` is on, without the target and what holds it,
--                                       the target's own box with its words and pictures, and each of its words
-- Zones are in AbsolutePosition's space (0 down is under Roblox's top bar). Reading them walks a screen's pieces, so
-- the callers keep what they get for ArrowRoom.EVERY seconds.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArrowClearRules = require(Shared:WaitForChild("ArrowClearRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local ArrowRoom = {}

ArrowRoom.EVERY = 0.5 -- seconds a caller keeps the zones it read

local HUD_LAYERS = { "HUD", "TopPills", "TakeBar" } -- the ScreenGuis that make up the HUD
-- the HUD's paid offers, whose words may be only a name ("Starter"): everything in one is one paid zone
local PAID =
	{ StarterAd = true, Offers = true, Starter = true, CoinBoost = true } :: { [string]: boolean }
local BIG = 0.4 -- of the screen both ways: a button this big is a cover that catches taps, not a thing to keep off

type Zone = ArrowClearRules.Zone
type Box = { min: Vector2, max: Vector2 }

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

return ArrowRoom
