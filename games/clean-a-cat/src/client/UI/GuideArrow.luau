--!strict
-- GuideArrow: the yellow arrow that sits beside the one thing to tap (switch showMeArrow, issue 2595; Derek
-- 2026-12-09: "when doing tutorial with spudds and clicking show me show yellow arrows beside what they should actually
-- be clicking ... and clear when it done"). It is the look only; which button it points at, and when it goes, is the
-- caller's (BubbleController).
--
--   GuideArrow.point(target, who, why)   the arrow beside `target` (a button), nudging toward it; nil hides it. `who`
--                              is the guide that asks (ArrowHoldRules.ORDER): always give it, or the call wins over
--                              any guide. `why`: can the player do it now, is it done (ArrowGateRules)
--   GuideArrow.clear(who)      takes the arrow away
--   GuideArrow.isShown()
--   GuideArrow.pointed()       the button it points at now, or nil
--
-- It builds its own layer the first time it is used, over the windows, and takes no touch, so the button under it
-- still works. It sits on the side of the button with more room (left of a button on the right half of the screen,
-- pointing right; right of one on the left half, pointing left) and hides while the button is off screen or scrolled
-- out of its list. Reduced Motion: the arrow holds still.
--
-- (switch arrowClear, issue 3884) It stands on the side of the button where it covers no other button and no words,
-- the button's own caption too, never on a paid button (ArrowClearRules.side), and the other yellow arrows wait while
-- it shows (UI/ArrowRoom).
--
-- (switch arrowHold, issue 4300) A guide clears only the arrow it holds and takes it only from one after it in the
-- order (ArrowHoldRules), so two guides that look at the screen several times a second never blink it between them.
--
-- (switch arrowGate, issue 4607) The arrow goes by itself the moment its `why` says the task cannot be done or is done.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArrowClearRules = require(Shared:WaitForChild("ArrowClearRules"))
local ArrowGateRules = require(Shared:WaitForChild("ArrowGateRules"))
local ArrowHoldRules = require(Shared:WaitForChild("ArrowHoldRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local ArrowRoom = require(script.Parent:WaitForChild("ArrowRoom"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local GuideArrow = {}

local SIZE = 64 -- design px: the arrow's box
local GAP = 6 -- design px between the button's edge and the arrow's tip
local NUDGE = 10 -- design px the arrow moves toward the button and back
local NUDGE_SECONDS = 1.1 -- one nudge, there and back
local ORDER = 30 -- over the windows (their layer), under the full screen moments (50)

type Parts = { layer: ScreenGui, holder: Frame, picture: GuiObject? }

local parts: Parts? = nil
local target: GuiObject? = nil
local heldBy: ArrowHoldRules.Holder? = nil -- (arrowHold) the guide whose arrow it is
local stays: ((now: number) -> boolean)? = nil -- (arrowGate) whether the arrow shown may stay
local stepping: RBXScriptConnection? = nil

-- (arrowClear) the side picked for the target, kept until the screen is read again
type Pick = {
	side: ArrowClearRules.Side?,
	share: number,
	lift: number, -- and how far over its middle it then stands, clear of the caption
	lean: number, -- how far it leans in over the target, walled in on every side
	before: Vector2, -- how far the target's words reach past its own box, up and left
	after: Vector2, -- and down and right
	readAt: number,
}
local pick: Pick? = nil

local function build(): Parts?
	if parts then
		return parts
	end
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return nil
	end
	local layer = Instance.new("ScreenGui")
	layer.Name = "CleanACat_GuideArrow"
	layer.ResetOnSpawn = false
	layer.IgnoreGuiInset = true
	layer.DisplayOrder = ORDER
	layer.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	layer.Enabled = false
	local holder = Instance.new("Frame")
	holder.Name = "Arrow"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.BackgroundTransparency = 1
	holder.Active = false
	holder.Parent = layer
	-- the Pointer picture points left (Spotlight's arrow, right of its button)
	local picture = Icons.draw("Pointer", holder)
	layer.Parent = playerGui
	parts = { layer = layer, holder = holder, picture = picture }
	return parts
end

-- Whether `gui` shows on screen: every ancestor visible, and inside the list that scrolls it.
local function onScreen(gui: GuiObject): boolean
	local at, size = gui.AbsolutePosition, gui.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		return false
	end
	local item: Instance? = gui
	while item and not item:IsA("LayerCollector") do
		if item:IsA("GuiObject") then
			local object = item :: GuiObject
			if not object.Visible then
				return false
			end
			if object ~= gui and object:IsA("ScrollingFrame") then
				local from, room = object.AbsolutePosition, object.AbsoluteSize
				local middle = at + size / 2
				if
					middle.X < from.X
					or middle.X > from.X + room.X
					or middle.Y < from.Y
					or middle.Y > from.Y + room.Y
				then
					return false
				end
			end
		end
		item = item.Parent
	end
	if item and item:IsA("ScreenGui") and not (item :: ScreenGui).Enabled then
		return false
	end
	return item ~= nil
end

-- (arrowClear) The arrow on the side of `lit` that covers nothing else; `nudge` px nearer than it rests.
local function placeClear(p: Parts, lit: GuiObject, scale: number, box: number, nudge: number)
	local origin = ArrowRoom.origin(p.layer)
	local at, size = lit.AbsolutePosition - origin, lit.AbsoluteSize
	local gap = ArrowClearRules.GAP * scale
	local reach = gap + NUDGE * scale
	local now = os.clock()
	local kept = pick
	if kept == nil or now - kept.readAt >= ArrowRoom.EVERY then
		local zones, own, words = ArrowRoom.around(lit)
		for _, list in { zones, words } do
			for _, zone in list do
				zone.min -= origin
				zone.max -= origin
			end
		end
		local min, max = own.min - origin, own.max - origin
		local screen = p.layer.AbsoluteSize
		local first: ArrowClearRules.Side = if kept and kept.side
			then kept.side
			elseif at.X + size.X / 2 > screen.X / 2 then "left"
			else "right"
		local side, share, lean, lift =
			ArrowClearRules.side(min, max, screen, box, reach, zones, first, words)
		kept = {
			side = side,
			share = share,
			lean = lean,
			lift = lift,
			before = at - min,
			after = max - (at + size),
			readAt = now,
		}
		pick = kept
	end
	local chosen = kept :: Pick
	if chosen.side == nil then
		p.holder.Visible = false
		return
	end
	local side = chosen.side :: string
	local min, max = at - chosen.before, at + size + chosen.after
	local away = ArrowClearRules.AWAY[side]
	local drawn = box * chosen.share
	local spot = (min + max) / 2
		- Vector2.new(0, chosen.lift)
		+ away * ((max - min) / 2 + Vector2.one * (reach - chosen.lean - nudge + drawn / 2))
	p.holder.Size = UDim2.fromOffset(drawn, drawn)
	p.holder.Position = UDim2.fromOffset(spot.X, spot.Y)
	if p.picture then
		p.picture.Rotation = ArrowClearRules.TURN[side]
	end
	p.holder.Visible = true
end

local function draw()
	local p, lit = parts, target
	if p == nil then
		return
	end
	if lit == nil or lit.Parent == nil or not onScreen(lit) then
		p.holder.Visible = false
		return
	end
	local scale = Kit.screenScale()
	local box = SIZE * scale
	if ArrowRoom.on() then
		local wave = 0
		if not Comfort.reducedMotion() then
			wave = 0.5 - 0.5 * math.cos(os.clock() / NUDGE_SECONDS * 2 * math.pi)
		end
		placeClear(p, lit, scale, box, wave * NUDGE * scale)
		return
	end
	local screen = p.layer.AbsoluteSize
	local at, size = lit.AbsolutePosition, lit.AbsoluteSize
	-- the button's own ScreenGui may keep the top inset; this layer ignores it, so add it back
	local holderGui = lit:FindFirstAncestorWhichIsA("ScreenGui")
	if holderGui and not holderGui.IgnoreGuiInset then
		at += game:GetService("GuiService"):GetGuiInset()
	end
	local middle = at + size / 2
	local fromRight = middle.X > screen.X / 2 -- the arrow left of the button, pointing right
	local nudge = 0
	if not Comfort.reducedMotion() then
		nudge = (0.5 - 0.5 * math.cos(os.clock() / NUDGE_SECONDS * 2 * math.pi)) * NUDGE * scale
	end
	local away = box / 2 + GAP * scale + (NUDGE * scale - nudge)
	local x = if fromRight then at.X - away else at.X + size.X + away
	p.holder.Size = UDim2.fromOffset(box, box)
	p.holder.Position = UDim2.fromOffset(x, middle.Y)
	if p.picture then
		p.picture.Rotation = if fromRight then 180 else 0
	end
	p.holder.Visible = true
end

local function place()
	if target ~= nil and stays ~= nil and not stays(os.clock()) then
		GuideArrow.clear(heldBy) -- (arrowGate) done, or not to be done now
		return
	end
	draw()
	local p = parts
	ArrowRoom.take("guide", p ~= nil and target ~= nil and p.holder.Visible)
end

-- (readyArrow, issue 3356) the button the arrow points at now, or nil. A second caller checks it is still its own
-- target before moving or clearing the arrow, so it never takes the tutorial's.
function GuideArrow.pointed(): GuiObject?
	return target
end

function GuideArrow.isShown(): boolean
	return target ~= nil
end

local function set(lit: GuiObject?, who: ArrowHoldRules.Holder?, why: ArrowGateRules.Why?)
	if
		who ~= nil
		and LiveFlags.isOn(ArrowHoldRules.FLAG)
		and not ArrowHoldRules.may(heldBy, who, lit == nil)
	then
		return
	end
	heldBy = if lit then who else nil
	stays = if lit then ArrowGateRules.watch(why, LiveFlags.isOn) else nil
	if lit == target then
		return
	end
	target = lit
	pick = nil
	local p = if lit then build() else parts
	if p == nil then
		return
	end
	p.layer.Enabled = lit ~= nil
	if lit and stepping == nil then
		stepping = RunService.RenderStepped:Connect(place)
	elseif lit == nil and stepping then
		stepping:Disconnect()
		stepping = nil
	end
	place()
end

function GuideArrow.clear(who: ArrowHoldRules.Holder?)
	set(nil, who, nil)
end

function GuideArrow.point(lit: GuiObject?, who: ArrowHoldRules.Holder?, why: ArrowGateRules.Why)
	set(if ArrowGateRules.may(why, LiveFlags.isOn) then lit else nil, who, why)
end

return GuideArrow
