--!strict
-- WarmTheme: the white and soft pink look in place of the pure purple, behind the switch warmTheme (issue 2543,
-- Derek 2026-12-09: "I don't like the purple design that we keep reusing for a lot of the menus ... It's just very
-- clashy, the pure purple. Don't use that design."). Every window, card and HUD piece still draws its own colours
-- (Kit, Window, Contrast, ButtonInk, each screen's own hexes); while the switch is on this module follows everything
-- under the PlayerGui and gives each purple the warm colour WarmThemeRules picks for it:
--   * text, text outlines and card edges (TextColor3, TextStrokeColor3, UIStroke.Color): the warm berry brown ink;
--   * backgrounds, gradients and image tints (BackgroundColor3, UIGradient.Color, ImageColor3): pale lilac to blush,
--     the deep purple panels to raspberry pink, the dark backdrop to a dim warm brown.
--   * the full-screen dims behind a window, the pet reveal, the shop card and the spotlight (each tagged with the
--     attribute WarmDim by the module that makes it): a plain soft charcoal, so no purple or pink tint over the world.
-- The rarity colours (Kit.RARITY, Epic and Special are purple on purpose) are kept, so a cat's rarity reads the same.
-- Each piece keeps its own colour in an attribute, so turning the switch off puts every piece back exactly. A window
-- that sets a new colour later gets it mapped the same way. Nothing is followed until the switch is first on, so with
-- it off this costs nothing.
--
--   WarmTheme.watch(root)   follows everything under root once the switch is first on (UI.init: PlayerGui)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GachaViewRules = require(Shared:WaitForChild("GachaViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local LookOnce = require(Shared:WaitForChild("LookOnce"))
local WarmThemeRules = require(Shared:WaitForChild("WarmThemeRules"))

local Kit = require(script.Parent:WaitForChild("Kit"))

local WarmTheme = {}

WarmTheme.FLAG = "warmTheme"
WarmTheme.DIM_TAG = "WarmDim" -- attribute (true) on a full-screen dim; modules set it by name, no require needed
-- attribute (true) on a piece whose background is a rarity tint on purpose (Portraits' Epic tile, switch epicLilac,
-- issue 3583): its background is left as drawn. Set before the piece is parented.
WarmTheme.KEEP_TAG = "WarmKeep"
local OWN = "Warm_" -- attribute prefix holding a piece's own colour while the switch is on

local keep: { Color3 } = {}
for _, colour in Kit.RARITY do
	table.insert(keep, colour)
end

-- (epicLilac, issue 3583) every screen's Epic colour: with the switch on, it and any lighter tint of it stay lilac
local LILAC_FLAG = "epicLilac"
local EPICS: { Color3 } = { Kit.RARITY.Epic, Color3.fromHex(GachaViewRules.COLOUR.Epic) }

local function lilac(c: Color3): boolean
	return LiveFlags.isOn(LILAC_FLAG) and WarmThemeRules.isTintOf(c, EPICS)
end

type Role = string -- "ink", "fill", "dim" or "sequence"

local function map(own: any, role: Role): any
	if (role == "ink" or role == "fill") and lilac(own :: Color3) then
		return own
	elseif role == "ink" then
		return WarmThemeRules.ink(own :: Color3, keep)
	elseif role == "fill" then
		return WarmThemeRules.fill(own :: Color3, keep, LiveFlags.isOn("warmGreys"))
	elseif role == "dim" then
		return WarmThemeRules.dim(own :: Color3)
	end
	if typeof(own) ~= "ColorSequence" then
		return own
	end
	local given: { ColorSequenceKeypoint }? = (own :: ColorSequence).Keypoints
	if given == nil then
		return own
	end
	local points: { ColorSequenceKeypoint } = {}
	local changed = false
	for _, point in given do
		local warm = if lilac(point.Value)
			then point.Value
			else WarmThemeRules.fill(point.Value, keep, LiveFlags.isOn("warmGreys"))
		changed = changed or warm ~= point.Value
		table.insert(points, ColorSequenceKeypoint.new(point.Time, warm))
	end
	return if changed then ColorSequence.new(points) else own
end

local function differs(a: any, b: any): boolean
	if typeof(a) == "ColorSequence" and typeof(b) == "ColorSequence" then
		local pa, pb = (a :: ColorSequence).Keypoints, (b :: ColorSequence).Keypoints
		if #pa ~= #pb then
			return true
		end
		for i, point in pa do
			if point.Time ~= pb[i].Time or point.Value ~= pb[i].Value then
				return true
			end
		end
		return false
	end
	return a ~= b
end

-- The colour properties of `piece` this module looks after, with the role of each.
local function rolesOf(piece: Instance): { [string]: Role }
	local roles: { [string]: Role } = {}
	if piece:IsA("UIStroke") then
		roles.Color = "ink"
	elseif piece:IsA("UIGradient") then
		roles.Color = "sequence"
	elseif piece:IsA("GuiObject") then
		if piece:GetAttribute(WarmTheme.KEEP_TAG) ~= true then
			roles.BackgroundColor3 = if piece:GetAttribute(WarmTheme.DIM_TAG) == true
				then "dim"
				else "fill"
		end
		if piece:IsA("TextLabel") or piece:IsA("TextButton") or piece:IsA("TextBox") then
			roles.TextColor3 = "ink"
			roles.TextStrokeColor3 = "ink"
		elseif piece:IsA("ImageLabel") or piece:IsA("ImageButton") then
			roles.ImageColor3 = "fill"
		end
	end
	return roles
end

-- Shows the warm colour while on, else the piece's own colour back.
local function set(piece: Instance, property: string, role: Role, on: boolean)
	local key = OWN .. property
	local kept = piece:GetAttribute(key)
	local own: any = if kept ~= nil then kept else (piece :: any)[property]
	local warm = map(own, role)
	if on and differs(warm, own) then
		if kept == nil then
			piece:SetAttribute(key, own)
		end
		if differs((piece :: any)[property], warm) then
			(piece :: any)[property] = warm
		end
	elseif kept ~= nil then
		piece:SetAttribute(key, nil);
		(piece :: any)[property] = kept
	end
end

local followed: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local lookedAt = LookOnce.new() -- (lookOnce, issue 4514) pieces coloured since a switch last changed
local roots: { Instance } = {}
local started = false

-- A later colour change by the piece's window: a purple is its own and is mapped again; a warm colour equal to our
-- map of the kept one is our own write; any other colour is the window's own and stays as it is.
local function follow(piece: Instance)
	if followed[piece] then
		return
	end
	followed[piece] = true
	if piece:IsA("GuiObject") then
		-- a dim tagged after it was drawn: its own colour (kept or current) is mapped again as a dim
		piece:GetAttributeChangedSignal(WarmTheme.DIM_TAG):Connect(function()
			local kept = piece:GetAttribute(OWN .. "BackgroundColor3")
			if kept ~= nil then
				piece:SetAttribute(OWN .. "BackgroundColor3", nil);
				(piece :: any).BackgroundColor3 = kept
			end
			set(
				piece,
				"BackgroundColor3",
				rolesOf(piece).BackgroundColor3,
				LiveFlags.isOn(WarmTheme.FLAG)
			)
		end)
	end
	for property in rolesOf(piece) do
		piece:GetPropertyChangedSignal(property):Connect(function()
			if not LiveFlags.isOn(WarmTheme.FLAG) then
				return
			end
			local role = rolesOf(piece)[property]
			local key = OWN .. property
			local now: any = (piece :: any)[property]
			local kept = piece:GetAttribute(key)
			if kept ~= nil and not differs(now, map(kept, role)) then
				return -- our own write
			end
			local warm = map(now, role)
			if differs(warm, now) then
				piece:SetAttribute(key, now);
				(piece :: any)[property] = warm
			elseif kept ~= nil then
				piece:SetAttribute(key, nil)
			end
		end)
	end
end

local function applyAll(root: Instance, on: boolean)
	lookedAt.again() -- a piece that is off the screen now is looked at when it comes back
	for property, role in rolesOf(root) do
		set(root, property, role, on)
	end
	for _, piece in root:GetDescendants() do
		for property, role in rolesOf(piece) do
			set(piece, property, role, on)
		end
	end
end

local function start(root: Instance)
	follow(root)
	for _, piece in root:GetDescendants() do
		follow(piece)
	end
	-- Roblox fires DescendantAdded for each piece of a subtree that arrives at once; a piece's own descendants are
	-- looked at too, so a whole window built before it is parented is covered either way.
	-- With lookOnce each piece is looked at once: the signals for what is inside do not walk through it all again.
	root.DescendantAdded:Connect(function(added: Instance)
		local once = LiveFlags.isOn(LookOnce.FLAG)
		if once and not lookedAt.fresh(added) then
			return
		end
		local on = LiveFlags.isOn(WarmTheme.FLAG)
		-- one at a time, not unpacked into one table: a whole HUD arrives with thousands of pieces, past Luau's
		-- limit on how many values one call can return (issue 2715: the text plugs took the HUD past it)
		local function look(piece: Instance)
			follow(piece)
			for property, role in rolesOf(piece) do
				set(piece, property, role, on)
			end
		end
		look(added)
		for _, piece in added:GetDescendants() do
			if not once or lookedAt.fresh(piece) then
				look(piece)
			end
		end
	end)
	applyAll(root, true)
end

function WarmTheme.watch(root: Instance)
	table.insert(roots, root)
	if started then
		start(root)
	elseif LiveFlags.isOn(WarmTheme.FLAG) then
		started = true
		for _, each in roots do
			start(each)
		end
	end
end

ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. WarmTheme.FLAG)
	:Connect(function()
		local on = LiveFlags.isOn(WarmTheme.FLAG)
		if on and not started then
			started = true
			for _, root in roots do
				start(root)
			end
		elseif started then
			for _, root in roots do
				applyAll(root, on)
			end
		end
	end)

-- (epicLilac) the switch turning on or off while the warm theme shows: every piece is looked at again
ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. LILAC_FLAG)
	:Connect(function()
		if started then
			local on = LiveFlags.isOn(WarmTheme.FLAG)
			for _, root in roots do
				applyAll(root, on)
			end
		end
	end)

return WarmTheme
