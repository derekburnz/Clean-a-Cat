--!strict
-- PadKey: one gamepad button's picture, for every guide that names a button (issue 3262; Derek 2026-12-16: "button
-- guides based on what device they are using / if console show console buttons"). The picture is Roblox's own for
-- the controller in the player's hands (UserInputService:GetImageForKeyCode: A on an Xbox pad, the cross on a
-- PlayStation pad), so nothing is uploaded. Under it sits a dark disc with the button's letter (PadKeyRules), which
-- shows until the picture has loaded and wherever Roblox has none. Never a button: it takes no press.
--
-- (switch padClear, issue 3882: in Studio every LB, RB, B and View picture was drawn over its letter and could not be
-- read) Roblox's pictures are white shapes with the letter cut out of them, so the letter goes and the dark disc stays
-- behind the picture: the cut reads dark on white on any window. IsLoaded turned true with no changed signal, so a
-- picture not there yet is looked at every PadKey.LOOK seconds, and until it is there only the letter shows.
--
--   PadKey.new(key, size, name?) -> Frame   `size` px tall in its layer; a letter of two or more is a short pill
--   PadKey.letter(key) -> string            the fallback letter for the controller in use
--   PadKey.clear(letter, picture)           the letter until its picture is there, then only the picture; for a
--                                           guide drawn elsewhere (HUD/TakeButton, LoadingScreen; issue 3933)
--   PadKey.dress(disc, key, plain, size)    (padNames) a guide's own round disc, `size` across, wears the key's letter
--                                           and picture; `plain` is its letter with the switch off
--   PadKey.image(key) -> string?            Roblox's picture for it, nil when it has none (the UI gate sets its own)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PadKeyRules = require(Shared:WaitForChild("PadKeyRules"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local PadKey = {}

PadKey.INK = Color3.fromHex("2E2A33") -- the dark disc of Suds's bubble letters (bubblePad), as a controller's own buttons
PadKey.WIDE = 1.5 -- a two letter pill's width, in heights
PadKey.CLEAR_FLAG = "padClear"
-- (switch padNames, issue 4417) the guides that named an Xbox pad's letters whatever the controller (the pills in the
-- world, Suds's bubble, the Take button's letter) use this module's picture and letter too: on a PlayStation pad "X"
-- is Square, not the cross the letter reads as
PadKey.NAMES_FLAG = "padNames"
PadKey.SMALL = 14 -- design px: (dress) two letters or more in a round disc
PadKey.LOOK = 0.1 -- seconds between looks at the pictures not loaded yet
-- a picture not loaded yet is all but clear, never wholly: Roblox may not fetch one it need not draw
PadKey.UNSEEN = 0.99

type Entry = { disc: TextLabel, picture: ImageLabel }

local waiting: { Entry } = {} -- the pictures not loaded yet
local looking = false

-- The letter or the picture, never both; true once the picture is there (nothing left to wait for).
local function draw(entry: Entry): boolean
	local disc, picture = entry.disc, entry.picture
	local there = picture.IsLoaded == true
	if LiveFlags.isOn(PadKey.CLEAR_FLAG) then
		disc.Visible = true
		disc.TextTransparency = if there then 1 else 0
		picture.ImageTransparency = if there then 0 else PadKey.UNSEEN
	else
		disc.Visible = not there
		disc.TextTransparency = 0
		picture.ImageTransparency = 0
	end
	return there
end

-- no guide shows without a gamepad, so nothing is looked at then
local function active(): boolean
	return LiveFlags.isOn(PadKey.CLEAR_FLAG) and Comfort.input() == Enum.PreferredInput.Gamepad
end

local function look()
	if looking or not active() then
		return
	end
	looking = true
	task.spawn(function()
		while #waiting > 0 and active() do
			for i = #waiting, 1, -1 do
				-- a destroyed picture has no parent
				if waiting[i].picture.Parent == nil or draw(waiting[i]) then
					table.remove(waiting, i)
				end
			end
			task.wait(PadKey.LOOK)
		end
		looking = false
	end)
end

local function wait(entry: Entry)
	for i = #waiting, 1, -1 do -- with the switch off nothing else clears the destroyed ones
		if waiting[i].picture.Parent == nil then
			table.remove(waiting, i)
		end
	end
	table.insert(waiting, entry)
	look()
end

-- the menu guide is made before the switches are read
ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. PadKey.CLEAR_FLAG)
	:Connect(look)
Comfort.onInputChanged(look)

local function family(): PadKeyRules.Family
	local ok, probe = pcall(function(): string
		return UserInputService:GetStringForKeyCode(Enum.KeyCode.ButtonA)
	end)
	return PadKeyRules.family(if ok and type(probe) == "string" then probe else nil)
end

function PadKey.letter(key: Enum.KeyCode): string
	return PadKeyRules.letter(key.Name, family())
end

function PadKey.image(key: Enum.KeyCode): string?
	local ok, image = pcall(function(): string
		return UserInputService:GetImageForKeyCode(key)
	end)
	return if ok and type(image) == "string" and image ~= "" then image else nil
end

-- `picture` stands in its parent already
function PadKey.clear(letter: TextLabel, picture: ImageLabel)
	local entry: Entry = { disc = letter, picture = picture }
	picture:GetPropertyChangedSignal("IsLoaded"):Connect(function()
		draw(entry)
	end)
	draw(entry)
	-- kept even when loaded with the switch still off: its flip clears the letter
	wait(entry)
end

function PadKey.dress(disc: TextLabel, key: Enum.KeyCode, plain: string, size: number)
	local on = LiveFlags.isOn(PadKey.NAMES_FLAG)
	local letter = if on then PadKey.letter(key) else plain
	local image = if on then PadKey.image(key) else nil
	local have = disc:FindFirstChild("Picture") :: ImageLabel?
	if have and have.Image ~= image then
		have:Destroy()
		have = nil
		disc.TextTransparency = 0
	end
	disc.Text = letter
	-- the disc keeps its place and its round shape: a letter of two or more ("Sq") is smaller in it
	local letterSize = if PadKeyRules.wide(letter) then PadKey.SMALL else size * 2 / 3
	disc.TextSize = Kit.keepText(letterSize)
	Kit.keepSmall(disc, letterSize) -- (bigTextTrue, issue 4512)
	if image == nil or have then
		return
	end
	local picture = Instance.new("ImageLabel")
	picture.Name = "Picture"
	picture.BackgroundTransparency = 1
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.Position = UDim2.fromScale(0.5, 0.5)
	picture.Size = UDim2.new(1, 4, 1, 4) -- over the disc's own white edge
	picture.ScaleType = Enum.ScaleType.Fit
	picture.Image = image :: string
	picture.Active = false
	picture.ZIndex = disc.ZIndex + 1
	picture.Parent = disc
	PadKey.clear(disc, picture)
end

function PadKey.new(key: Enum.KeyCode, size: number, name: string?): Frame
	local letter = PadKey.letter(key)
	local wide = PadKeyRules.wide(letter)
	local holder = Instance.new("Frame")
	holder.Name = name or ("PadKey" .. key.Name)
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(math.round(size * PadKeyRules.width(letter)), size)
	holder.Active = false

	local disc = Instance.new("TextLabel")
	disc.Name = "Disc"
	disc.Size = UDim2.new(1, -4, 1, -4)
	disc.Position = UDim2.fromOffset(2, 2)
	disc.BackgroundColor3 = PadKey.INK
	disc.Font = Kit.FONT
	disc.Text = letter
	disc.TextColor3 = Kit.WHITE
	-- the letter keeps its size at every player text size, as the bubble's letters do (issue 3045)
	-- never under 13 design px: a window on a small phone draws at 0.75, and the gate wants 9 real px
	local letterSize = math.max(13, math.floor(size * (if wide then 0.5 else 0.6)))
	disc.TextSize = Kit.keepText(letterSize)
	Kit.keepSmall(disc, letterSize) -- (bigTextTrue, issue 4512)
	disc.Active = false
	Kit.corner(disc, UDim.new(0.5, 0))
	local edge = Kit.stroke(disc, 2)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Kit.WHITE
	disc.Parent = holder

	local image = PadKey.image(key)
	if image then
		local picture = Instance.new("ImageLabel")
		picture.Name = "Picture"
		picture.BackgroundTransparency = 1
		picture.Size = UDim2.fromScale(1, 1)
		picture.ScaleType = Enum.ScaleType.Fit
		picture.Image = image
		picture.Active = false
		picture.Parent = holder
		-- the letter stays until the picture is really there, so a guide is never blank
		PadKey.clear(disc, picture)
	end
	return holder
end

return PadKey
