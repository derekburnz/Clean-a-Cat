--!strict
-- EquipNow: the "Equip now" button on a pop up that shows a new look (switch equipNow, issue 4186; EquipNowRules).
-- Derek, 2026-12-23: "when getting decor/cosmetics for first time give an equip now button that equips it and closes
-- the pop up". It keeps the looks the player just got that are not on (CosmeticsController tells it each wear state
-- the server sends), and draws one green button with the look's picture beside the words. The pop up that holds the
-- button (UI/RewardPop, UI/GlobeOpen) closes itself on the tap; the wear ask goes out through the controller, and the
-- server puts on only what the save owns. With the switch off it keeps nothing and offers nothing.
--
--   EquipNow.seen(state)              the wear state as the server last sent it (CosmeticsController)
--   EquipNow.onWear(fn)               fn(kind, id) sends one wear ask (CosmeticsController)
--   EquipNow.offer(window?)           the looks a pop up may offer now, empty for none
--   EquipNow.watch(fn) -> stop        fn runs when a new look lands (a pop up already showing adds the button)
--   EquipNow.button(parent, looks, look)   the green button, sized in the parent's own px
--   EquipNow.wear(looks)              sends the asks for `looks` and forgets them
--   EquipNow.drop(looks)              forgets them: the pop up closed with the plain close
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EquipNowRules = require(Shared:WaitForChild("EquipNowRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PassWearRules = require(Shared:WaitForChild("PassWearRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local EquipNow = {}

export type Look = EquipNowRules.Look
-- How the button is drawn, in the px of the card that holds it: its size, the words' size and the picture's side.
export type ButtonLook = { wide: number, tall: number, text: number, picture: number }

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("8BE38F"), Color3.fromHex("43B54A")
local BERRY = Color3.fromHex("5A2B36") -- the warm dark outline, as on the Snow Globe's buttons

local state: PassWearRules.State? = nil
local fresh: { Look } = {}
local send: ((kind: string, id: string) -> ())? = nil
local watchers: { [number]: () -> () } = {}
local watchCount = 0

function EquipNow.on(): boolean
	return LiveFlags.isOn(EquipNowRules.FLAG)
end

function EquipNow.seen(next: PassWearRules.State?)
	if not EquipNow.on() then
		state = nil
		if #fresh > 0 then
			table.clear(fresh)
		end
		return
	end
	local now = os.clock()
	local new = EquipNowRules.fresh(state, next, now)
	state = next
	-- only what a pop up could still take stays in the list
	fresh = EquipNowRules.keep(fresh, next, now, EquipNowRules.ROLL_WINDOW)
	if #new == 0 then
		return
	end
	fresh = EquipNowRules.without(fresh, new)
	table.move(new, 1, #new, #fresh + 1, fresh)
	for _, fn in table.clone(watchers) do
		task.spawn(fn)
	end
end

function EquipNow.onWear(fn: (kind: string, id: string) -> ())
	send = fn
end

function EquipNow.offer(window: number?): { Look }
	if not EquipNow.on() or #fresh == 0 then
		return {}
	end
	return EquipNowRules.offer(fresh, state, os.clock(), window or EquipNowRules.WINDOW)
end

function EquipNow.watch(fn: () -> ()): () -> ()
	watchCount += 1
	local key = watchCount
	watchers[key] = fn
	return function()
		watchers[key] = nil
	end
end

function EquipNow.drop(looks: { Look })
	fresh = EquipNowRules.without(fresh, looks)
end

function EquipNow.wear(looks: { Look })
	EquipNow.drop(looks)
	local fn = send
	if fn == nil then
		return
	end
	for _, look in looks do
		fn(look.kind, look.id)
	end
end

-- The green button: the look's picture, then "Equip now" in white with a dark outline on a child label (a gradient
-- on the button would tint its own words). The caller places it and connects its tap.
function EquipNow.button(parent: Instance, looks: { Look }, look: ButtonLook): TextButton
	local b = Instance.new("TextButton")
	b.Name = "EquipNow"
	b.Text = ""
	b.AutoButtonColor = true
	b.BackgroundColor3 = Kit.WHITE
	b.Size = UDim2.fromOffset(look.wide, look.tall)
	b:SetAttribute("Says", EquipNowRules.says(looks))
	Kit.corner(b, UDim.new(0, math.floor(look.tall * 0.3)))
	local rim = Kit.stroke(b, 3)
	rim.Color = BERRY
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local fill = Instance.new("UIGradient")
	fill.Color = ColorSequence.new(GREEN_TOP, GREEN_BOTTOM)
	fill.Rotation = 90
	fill.Parent = b
	local row = Instance.new("Frame")
	row.Name = "Row"
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromScale(1, 1)
	row.Parent = b
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, math.floor(look.tall * 0.12))
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row
	local icon = EquipNowRules.icon(looks)
	if icon ~= nil then
		local pic = Instance.new("Frame")
		pic.Name = "Pic"
		pic.BackgroundTransparency = 1
		pic.Size = UDim2.fromOffset(look.picture, look.picture)
		pic.LayoutOrder = 1
		pic.Parent = row
		Icons.draw(icon, pic)
	end
	local label = Kit.outlined("Words", row)
	label.Text = EquipNowRules.WORDS
	label.TextSize = look.text
	label.LayoutOrder = 2
	local outline = label:FindFirstChildOfClass("UIStroke") :: UIStroke?
	if outline then
		outline.Color = BERRY
	end
	local limit = label:FindFirstChildOfClass("UITextSizeConstraint")
	if limit then
		limit:Destroy() -- sized by the caller, with its own floor
	end
	b.Parent = parent
	return b
end

return EquipNow
