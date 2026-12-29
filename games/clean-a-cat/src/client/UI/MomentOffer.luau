--!strict
-- MomentOffer (switch momentOffer, issue 5142): the next coin pass as one small calm row inside what is already on
-- screen: a wash recap's foot (UI/Recap) and the card of an item the player is short of coins for (UI/BuildWindow,
-- UI/SupplyWindow). Its picture, two short lines and the price; the whole row is one button. It opens nothing itself:
-- a tap goes to MomentOfferController, which asks for Roblox's own prompt.
--
--   MomentOffer.set(offer)        the offer the windows show now, nil for none (the controller)
--   MomentOffer.now()             that offer, for a window that draws itself
--   MomentOffer.onChanged(fn)     fn() when it changes: the window draws again
--   MomentOffer.onTap(fn)         fn(key, place) on a tap
--   MomentOffer.forRecap          set by the controller: the offer for this recap, or nil
--   MomentOffer.onRecap           set by the controller: a recap's offer is on screen for the first time
--   MomentOffer.draw(parent, offer, place, height, room)   the row in `parent`, `height` design px tall and at most
--                                 `room` wide, kept when nothing changed; nil (and none there) for no offer or no room
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MomentOfferRules = require(Shared:WaitForChild("MomentOfferRules"))
local RecapRules = require(Shared:WaitForChild("RecapRules"))
local StarterStackRules = require(Shared:WaitForChild("StarterStackRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local ShopLook = require(script.Parent:WaitForChild("ShopLook"))
local SmallFit = require(script.Parent:WaitForChild("SmallFit"))

local MomentOffer = {}

export type Offer = MomentOfferRules.Offer

-- Design px
local NAME = "MomentOffer"
local TOP, UNDER, PRICE = 22, 18, 22 -- the words' sizes
local PIC, PILL = 44, 40 -- the picture's side and the price's height
local GAP = 6
local PILL_PAD = 10
local SLACK = 1.08 -- a phone draws words wider than they measure
local KEY = "OfferKey"

MomentOffer.forRecap = nil :: ((recap: RecapRules.Recap) -> Offer?)?
MomentOffer.onRecap = nil :: (() -> ())?

local current: Offer? = nil
local changed: { () -> () } = {}
local tapped: { (key: string, place: string) -> () } = {}

function MomentOffer.set(offer: Offer?)
	local was = current
	current = offer
	if
		(was and was.key) ~= (offer and offer.key)
		or (was and was.price) ~= (offer and offer.price)
	then
		for _, fn in changed do
			fn()
		end
	end
end

function MomentOffer.now(): Offer?
	return current
end

function MomentOffer.onChanged(fn: () -> ())
	table.insert(changed, fn)
end

function MomentOffer.onTap(fn: (key: string, place: string) -> ())
	table.insert(tapped, fn)
end

local function wide(text: string, size: number): number
	return math.ceil(SmallFit.measure(text, size) * SLACK)
end

local function line(name: string, text: string, size: number, parent: Instance): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.INK
	label.TextXAlignment = Enum.TextXAlignment.Left
	Kit.minText(label)
	SmallFit.hold(label, size)
	label.Text = text
	label.Parent = parent
	return label
end

function MomentOffer.draw(
	parent: Instance,
	offer: Offer?,
	place: string,
	height: number,
	room: number
): TextButton?
	local old = parent:FindFirstChild(NAME) :: TextButton?
	if offer == nil then
		if old then
			old:Destroy()
		end
		return nil
	end
	local top, under = MomentOfferRules.words(offer)
	local price = StarterStackRules.price(offer.price)
	local pillW = wide(price, PRICE) + 2 * PILL_PAD
	local textW = math.max(wide(top, TOP), wide(under, UNDER))
	local pic = math.min(PIC, height - 4)
	-- with little room the picture goes first, then a window's small line; the name and the price stay, or nothing shows
	local width = textW + GAP + pillW
	local lone = width > room and offer.extra == nil
	if lone then
		textW = wide(top, TOP)
		width = textW + GAP + pillW
	end
	local pictured = width + pic + GAP <= room
	if pictured then
		width += pic + GAP
	elseif width > room then
		if old then
			old:Destroy()
		end
		return nil
	end
	local key = `{offer.key}|{top}|{price}|{height}|{width}|{SmallFit.grow()}`
	if old then
		if old:GetAttribute(KEY) == key then
			return old
		end
		old:Destroy()
	end

	local button = Instance.new("TextButton")
	button.Name = NAME
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	button.Size = UDim2.fromOffset(width, height)
	button:SetAttribute(KEY, key)
	button:SetAttribute("RobuxBuy", true) -- (gamepadSafeBuy) never the gamepad's first pick
	button:SetAttribute("Says", MomentOfferRules.says(offer))
	local x = 0
	if pictured then
		local box = Instance.new("Frame")
		box.Name = "Pic"
		box.BackgroundTransparency = 1
		box.AnchorPoint = Vector2.new(0, 0.5)
		box.Position = UDim2.fromScale(0, 0.5)
		box.Size = UDim2.fromOffset(pic, pic)
		box.Parent = button
		Icons.draw(offer.icon, box)
		x = pic + GAP
	end
	local first = line("Top", top, TOP, button)
	first.AnchorPoint = Vector2.new(0, if lone then 0.5 else 1)
	first.Position = UDim2.new(0, x, 0.5, if lone then 0 else 2)
	first.Size = UDim2.fromOffset(textW, TOP + 2)
	if not lone then
		local second = line("Under", under, UNDER, button)
		second.Position = UDim2.new(0, x, 0.5, 2)
		second.Size = UDim2.fromOffset(textW, UNDER + 2)
	end
	local pill = Instance.new("Frame")
	pill.Name = "Price"
	pill.AnchorPoint = Vector2.new(1, 0.5)
	pill.Position = UDim2.fromScale(1, 0.5)
	pill.Size = UDim2.fromOffset(pillW, math.min(PILL, height - 6))
	pill.BackgroundColor3 = Kit.WHITE
	local face = Instance.new("UIGradient")
	face.Rotation = 90
	face.Color = ColorSequence.new(ShopLook.BUY_TOP, ShopLook.BUY_BOTTOM)
	face.Parent = pill
	Kit.corner(pill, UDim.new(0, 12))
	Kit.stroke(pill, 3)
	pill.Parent = button
	local cost = line("Robux", price, PRICE, pill)
	cost.TextXAlignment = Enum.TextXAlignment.Center
	cost.Size = UDim2.fromScale(1, 1)
	button.Parent = parent
	Motion.press(button)
	local pass = offer.key
	button.Activated:Connect(function()
		for _, fn in tapped do
			task.spawn(fn, pass, place)
		end
	end)
	return button
end

return MomentOffer
