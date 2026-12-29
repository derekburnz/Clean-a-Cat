--!strict
-- Settings: the Settings card (#230), from Design-Agent's draft (settings.html). Behind the live switch settingsCard,
-- off by default: while it is off the starter Menu opens the example window as before and nothing here shows.
--
--   Settings.build(root, onChange)   makes the window once and returns its layer (UI registers it as "Settings")
--   Settings.show(settings)          draws these values (a SettingsRules.Settings)
--
-- Rows: the Music and Sounds sliders (the whole slider is the touch area; a gamepad press steps it a quarter down
-- to 0 and back up), then
-- Less screen shake and Less sparkle as switches that say On or Off in words, then "Odds on boards", an info line
-- with no switch because the game never hides odds. A wide screen has one column; a phone held sideways has two, so
-- nothing scrolls. Nothing here is destructive. UI never fires remotes: onChange(settings) runs on every change and
-- SettingsController applies it.
--
-- "Visitors can come in" (issue 520, switch visiting) is a switch row like the others, but its value is the server's
-- (the Player attribute VisitorsAllowed, nil while visiting is off, and then the row is hidden): a press asks the
-- server (SettingsCard.onVisitors) and the switch moves only when the server's answer comes back (setVisitors).
--
-- "HUD size" (issue 2216, switch hudSize, shown with hudQuick): three picture buttons, the HUD's Shop picture small,
-- middling and big, for Small, Normal and Large; the picked one is green. UI/HudSize applies it to the quick menu.
-- "Rare finds" (issue 2057, switch rareShout) hides the gold banner shown when someone on any server gets a Legendary;
-- the row shows only while the switch is on.
--
-- "Songs" (issue 2514, switch musicPlayer): the music player, three picture buttons. Shuffle (green while on, the
-- default), the song list (its picture is the song playing: the music note for a spa song, the lit tree for a
-- Christmas one) and Skip. The list opens only on a tap, over the card, one picture and name per song, the one
-- playing in green; a tap on a song plays it and closes the list, and so does the X. The Songs button's picture
-- shows the kind of song playing. setMusic(state) draws it; onMusic(fn(action, value)) runs on "shuffle" (on), "skip" and "pick" (id),
-- and SettingsController hands them to Audio. Hidden while the switch is off or no song can play.
--
-- Dropdowns (issue 2716, switch settingsDropdowns; Derek 2026-12-09: "dropdown menus with options in text are better
-- for these"): while on, HUD size and Songs are each one UI/Dropdown in place of their row of picture boxes. HUD size
-- lists Small, Normal and Big, each with the Shop picture at that size; Songs lists Shuffle and then every song, each
-- with its picture, and keeps Skip as one button beside it. Picking a song turns shuffle off (Audio.pickTrack); picking
-- Shuffle turns it back on.
--
-- "Camera mode" (issue 2777, switch cameraMode; Derek 2026-12-10: "a camera mode to settings that when toggled on hides
-- all ui other then settings etc good for videos"): a switch row like the others, but its value is UI/CameraMode's and
-- is never saved: a press turns camera mode on or off at once, and the row follows CameraMode.onChanged. Hidden while
-- the switch is off.
--
-- "Time of day" and "Zoom" (issue 2793, switch cameraLook): two rows under Camera mode, shown only while camera mode is
-- on. Time of day is one UI/Dropdown (Auto, Day, Dusk, Night, each with its picture) that locks the sky for the
-- shot; Zoom is a slider like Music's, wide at the left and close at the right. Their values are UI/CameraMode's and
-- never saved.
--
-- "Hints" (issue 2777, switch hintsToggle; Derek 2026-12-10: "remove highlights/tutorial highlights can also make this
-- a toggle setting will be good for experienced players and videos"): a saved switch row, on by default; off, the
-- yellow guides, outlines, hands and pointers go (UI/Hints). Hidden while the switch is off.
--
-- "Reset save" (issue 3783, switch resetAnyone; Derek 2026-12-21: "add a reset save button in settings to bottom right
-- and make players confirm it"): while the server says CanResetSave and the switch is on, the last row of the grid, so
-- it sits at the bottom right under Odds on boards. The whole row and its red Reset pill open UI/ResetConfirm over the
-- card; the old "Reset my game" footer button hides then (one way in).
--
-- "Tips on screen" from the draft waits until the game has tips to turn off: a switch that does nothing would mislead.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SettingsRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SettingsRules"))

local CameraLookRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CameraLookRules"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local OwnerModeRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("OwnerModeRules"))
local RoomFillRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RoomFillRules"))

local ButtonPic = require(script.Parent:WaitForChild("ButtonPic"))
local CameraMode = require(script.Parent:WaitForChild("CameraMode"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local DeviceWords = require(script.Parent:WaitForChild("DeviceWords"))
local Dropdown = require(script.Parent:WaitForChild("Dropdown"))
local HudSize = require(script.Parent:WaitForChild("HudSize"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local PadKey = require(script.Parent:WaitForChild("PadKey"))
local ResetConfirm = require(script.Parent:WaitForChild("ResetConfirm"))
local RoomFill = require(script.Parent:WaitForChild("RoomFill"))
local Window = require(script.Parent:WaitForChild("Window"))

local SettingsCard = {}

type Settings = SettingsRules.Settings
type RowKind = "slider" | "toggle" | "info" | "choice" | "player" | "pick" | "action"
type RowSpec = { key: string, kind: RowKind, icon: string, say: string, detail: string? }

local ROWS: { RowSpec } = {
	{ key = "music", kind = "slider", icon = "Music", say = "Music" },
	{ key = "sounds", kind = "slider", icon = "Speaker", say = "Sounds" },
	-- (musicPlayer, issue 2514) hidden while the switch is off; no detail line: a song's name did not fit beside the
	-- three buttons on a small phone, and the Songs button's picture and the list's green row show the song playing
	{ key = "song", kind = "player", icon = "Music", say = "Songs" },
	{
		key = "lessShake",
		kind = "toggle",
		icon = "Shake",
		say = "Less screen shake",
		detail = "Softer bumps",
	},
	{
		key = "lessSparkle",
		kind = "toggle",
		icon = "Sparkle",
		say = "Less sparkle",
		detail = "Fewer flashes",
	},
	{
		key = "hudSize",
		kind = "choice",
		icon = "Shop",
		say = "HUD size", -- no detail line: the three pictures say it, and the row stays narrow beside them
	},
	{
		key = "rareShouts", -- (rareShout, issue 2057) hidden while the switch is off
		kind = "toggle",
		icon = "Crown",
		say = "Rare finds",
		detail = "Others' Legendary finds",
	},
	{
		key = "cameraMode", -- (cameraMode, issue 2777) hidden while the switch is off; never saved
		kind = "toggle",
		icon = "Camera",
		say = "Camera mode",
		detail = "Hide buttons for videos",
	},
	-- (cameraLook, issue 2793) shown only while camera mode is on; never saved
	{ key = "cameraTime", kind = "pick", icon = "Sun", say = "Time of day" },
	-- (ownerMode and ownerSpectate, issues 3385 and 3386) the game owner's rows, shown to nobody else
	{ key = "ownerMode", kind = "pick", icon = "Crown", say = "Owner mode" },
	{ key = "ownerSpectate", kind = "pick", icon = "Camera", say = "Spectate" },
	{ key = "cameraZoom", kind = "slider", icon = "Zoom", say = "Zoom" },
	{
		key = "hints", -- (hintsToggle, issue 2777) hidden while the switch is off
		kind = "toggle",
		icon = "Pointer",
		say = "Hints",
		detail = "Yellow guides and hands",
	},
	{
		key = "visitors",
		kind = "toggle",
		icon = "Helper",
		say = "Visitors can come in",
		detail = "Others may visit your spa",
	},
	{
		key = "odds",
		kind = "info",
		icon = "Dice",
		say = "Odds on boards",
		detail = "Always shown, for every cat",
	},
	{
		key = "resetSave", -- (resetAnyone, issue 3783) last, so it sits at the bottom right; opens UI/ResetConfirm
		kind = "action",
		icon = "ResetMark",
		say = "Reset save",
		detail = "Start over",
	},
}
local ANYONE_FLAG = "resetAnyone" -- ResetRules.ANYONE_FLAG: the Reset save row (issue 3783)
local HINTS_FLAG = "hintsToggle" -- UI/Hints.FLAG: the Hints row (issue 2777)
local MUSIC_FLAG = "musicPlayer" -- the Songs row (issue 2514)
local DROP_FLAG = "settingsDropdowns" -- HUD size and Songs as dropdowns (issue 2716)
local DROP_WIDTH = 210 -- design px: the most a dropdown takes in its row
local DROP_WIDTH_SONGS = 290 -- design px: the most the Songs dropdown takes (a song's name is long)
local DROP_MIN = 150 -- design px: the least, so "Normal" or a song's first word still reads
local BIG_ROWS_FLAG = "bigTextRows" -- (issue 4459) rows with Roblox's bigger text sizes on the smallest phone
local DROP_MIN_BIG = 172 -- design px: DROP_MIN while the player's text is bigger, so "Normal" is whole
local WORDS_GAP = 6 -- design px between a row's words and its switch
local HUD_SIZE_WORDS: { [string]: string } = { small = "Small", normal = "Normal", large = "Big" }
local RARE_FLAG = "rareShout" -- RareShoutRules.FLAG: the Rare finds row (issue 2057)
local ROW_CARDS_FLAG = "menuContrast3" -- each row on a white card (issue 1096, UI/ButtonInk)
local SHORT_FIRST_COLUMN = 3 -- rows in the left column on a short screen
local TIGHT_ROW = 59 -- design px: the least a row gets when a short screen's column holds more (44 real px to tap at 0.75)
-- switch settingsGrid (issue 1220, Derek 2026-11-29: "clean up the menu so you can see more at once maybe some stuff
-- can go side by side"): two columns on every screen wide enough, the rows split evenly with a small gap between their
-- cards, and Send feedback beside Reset my game in one row along the bottom, the way simulator settings menus lay out a
-- grid of switch tiles over a row of actions. The desktop card is wider and about a third less tall.
local GRID_FLAG = "settingsGrid"
local GRID_WIDTH = 880 -- design px: the full card's width with the grid
local GRID_ROW_GAP = 8 -- design px between two row cards
local GRID_SLIDER_LABEL = 100 -- design px for "Music" or "Sounds" beside its slider
local GRID_MIN_COLUMN = 330 -- design px: a narrower column goes back to one column
-- switch shortMenuFit (issue 2744, QA issue 2714: on the shortest phones, 705 x 338, the grid's rows pushed Send
-- feedback and Reset my game 11 to 22 px past the bottom): on a short screen the grid's rows sit in a list that
-- scrolls, sized to all its rows, so the window (switch windowRoom) shortens that list and not the buttons, which
-- stay on screen under it with the X.
local FIT_FLAG = "shortMenuFit"
local FIT_BAR = 8 -- design px: the list's scroll bar, in the card's right padding
local FIT_EDGE = 3 -- design px of room around the row cards, so the list never cuts their outline
local FIT_OVERHANG = 28 -- design px the X may stand above the card (Window's FIT_OVERHANG)
local FIT_TINY_BAND = 46 -- design px: the band on a very short screen (Window's TINY_BAND)
local FIT_BUTTON = 60 -- design px: Send feedback and Reset my game on a short screen
-- switch settingsEdges (issue 3278, Derek's phone picture of 2026-12-16: "some of the ui is cut off on the sides and
-- the buttons for thing like shuffle are out of their bounds"): a row's white card stands CARD_OVER px wider than its
-- row on each side, plus its outline, and the scrolling list gave it FIT_EDGE px, so the list cut the left column's
-- outline and the right column's cards ran under the scroll bar. With the switch the list keeps the cards' whole
-- overhang clear on the left and the overhang, a gap and the bar clear on the right; a row is tall enough for its
-- card to hold a dropdown or Skip (CHOICE tall in a row TIGHT_ROW tall stood past the card top and bottom; the list
-- scrolls, so its rows need not tighten); and a row whose second line the switch shortText drops (Odds on boards)
-- centres its name, with its tick under the middle of the switches.
local EDGE_FLAG = "settingsEdges"
local CARD_OVER = 8 -- design px a row's card stands past its row at each side
local CARD_STROKE = 3 -- design px: the card's outline
local EDGE_LEFT = CARD_OVER + CARD_STROKE + 1 -- design px the list keeps clear left of its columns
local EDGE_BAR_GAP = 3 -- design px between the right column's outline and the scroll bar
local EDGE_RIGHT = CARD_OVER + CARD_STROKE + EDGE_BAR_GAP + FIT_BAR -- design px the list keeps clear on the right

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local OFF_TOP, OFF_BOTTOM = Color3.fromHex("E4DBD2"), Color3.fromHex("CFC2B4")
local TRACK = Color3.fromHex("F7E9DA")
local FILL_TOP, FILL_BOTTOM = Color3.fromHex("BFE9FF"), Color3.fromHex("4FB4F0")
local THUMB = 48 -- design px: the slider's bubble
local SLIDER_TOUCH = 60 -- design px tall: the slider's touch area, 45 real px at the smallest scale (44 needed)
local TRACK_HEIGHT = 18
local SCREEN_MARGIN = 64 -- design px kept clear beside the window
local QUICK_FLAG = "hudQuick" -- (hudSize) the size scales the quick menu, so the row shows only with it
local CHOICE = 59 -- design px: one HUD size button, 44 real px at the smallest scale, as tall as TIGHT_ROW
local CHOICE_GAP = 8 -- design px between the size buttons
-- (settingsEdges) design px: a row whose card (6 px less tall) holds a dropdown or Skip and its outline with 2 px spare
local EDGE_ROW = CHOICE + 6 + 2 * (3 + 2)
local CHOICE_PICTURE: { [string]: number } = { small = 0.5, normal = 0.68, large = 0.86 } -- of a size button's side

-- Sizes in design pixels: full, then compact for a short screen.
local SIZES = {
	full = {
		width = 760,
		band = 72,
		title = 38,
		badge = 96,
		padX = 26,
		padY = 12,
		gap = 26,
		row = 74,
		icon = 40,
		label = 24,
		detail = 19,
		sliderLabel = 150,
		switchW = 92,
		switchH = 46,
		knob = 34,
	},
	short = {
		width = 900,
		band = 56,
		title = 32,
		badge = 80,
		padX = 18,
		padY = 8, -- 2 px more than before: Close sat 0.8 px from the first row's switch (issue 1816)
		gap = 26,
		row = 74,
		icon = 34,
		label = 22,
		detail = 19,
		sliderLabel = 86,
		switchW = 86,
		switchH = 44,
		knob = 32,
	},
}
type Sizes = typeof(SIZES.full)

type Row = {
	spec: RowSpec,
	frame: GuiObject,
	line: Frame,
	card: Frame, -- (menuContrast3) the white card behind the row, in place of the dividing line
	iconBox: Frame,
	words: Frame,
	say: TextLabel,
	detail: TextLabel?,
	-- slider rows
	slider: TextButton?,
	fill: Frame?,
	thumb: Frame?,
	-- toggle rows
	switch: Frame?,
	switchGradient: UIGradient?,
	switchWord: TextLabel?,
	knob: Frame?,
	-- info rows
	check: Frame?,
	-- action rows (resetAnyone): the red Reset pill and its words
	pill: Frame?,
	pillWords: TextLabel?,
	-- choice rows (hudSize): a button per size, smallest first, with its gradient
	choices: { TextButton }?,
	choiceGradients: { UIGradient }?,
	-- player rows (musicPlayer): Shuffle, Songs, Skip, left to right, with their gradients
	player: { TextButton }?,
	playerGradients: { UIGradient }?,
	-- (settingsDropdowns) the row's dropdown, in place of its picture boxes
	drop: Dropdown.Dropdown?,
}

type Parts = {
	window: Window.Window,
	pad: UIPadding,
	columns: { Frame },
	columnLists: { UIListLayout },
	bodyList: UIListLayout,
	grid: Frame, -- (settingsGrid) holds the two columns, above the footer
	gridScroll: ScrollingFrame, -- (shortMenuFit) holds the grid on a short screen, so its rows scroll
	gridPad: UIPadding, -- (settingsEdges) the list's own padding: the room its row cards' outlines need
	footer: Frame, -- (settingsGrid) Send feedback and Reset my game side by side
	rows: { Row },
	reset: TextButton,
	feedback: TextButton,
	songList: Frame, -- (musicPlayer) the song list over the card
	songItems: ScrollingFrame,
}

export type MusicTrack = { id: string, name: string, kind: string }
export type MusicView = { track: string?, shuffle: boolean, tracks: { MusicTrack } }

local parts: Parts? = nil
local music: MusicView? = nil -- (musicPlayer) what Audio says is playing
local musicListeners: { (action: string, value: any) -> () } = {}
local songKind: string? = nil -- the kind the Songs button's picture shows
local PLAYER_PICTURE = 0.7 -- of a player button's side
local current: Settings = SettingsRules.defaults()
local changed: ((Settings) -> ())? = nil
local visitors: boolean? = nil -- the server's VisitorsAllowed; nil hides the row
local visitorListeners: { (allowed: boolean) -> () } = {}
-- "Reset my game" (issue 1037, switch resetSave): shown only while the server says CanResetSave; the first tap arms it,
-- a second tap within ARM_SECONDS asks the server, so one stray tap never wipes a save
local canReset = false
local resetListeners: { () -> () } = {}
local armedAt: number? = nil
local ARM_SECONDS = 4
local RESET_TOP, RESET_BOTTOM = Color3.fromHex("FF7062"), Color3.fromHex("E83A3A")
local RESET_TEXT = "Reset my game"
local RESET_SURE = "Tap again to wipe it all"
-- "Send feedback" (issue 1081, switch feedback): opens the Feedback card; after a send it thanks, and after
-- FeedbackRules.PER_VISIT sends this visit it stops offering
local feedbackOn = false
local feedbackSent = 0
local feedbackMax = 3
local feedbackListeners: { () -> () } = {}
local FEEDBACK_TOP, FEEDBACK_BOTTOM = Color3.fromHex("C9A8FF"), Color3.fromHex("9A6BEA")
local FEEDBACK_TEXT = "Send feedback"
local FEEDBACK_MORE = "Sent, thank you! Send more"
local FEEDBACK_DONE = "Sent, thank you!"

-- (resetAnyone) Whether the Reset save row stands in for the footer's Reset my game.
local function resetRow(): boolean
	return canReset and LiveFlags.isOn(ANYONE_FLAG)
end

-- The footer's Reset my game: the server says CanResetSave and the Reset save row is not shown.
local function footReset(): boolean
	return canReset and not LiveFlags.isOn(ANYONE_FLAG)
end

-- A switch row's value: the visitors row reads the server's, the others the saved settings.
local function toggleOn(key: string): boolean
	if key == "visitors" then
		return visitors == true
	end
	if key == "rareShouts" then
		return current.rareShouts
	end
	if key == "cameraMode" then
		return CameraMode.isOn()
	end
	if key == "hints" then
		return current.hints
	end
	return if key == "lessShake" then current.lessShake else current.lessSparkle
end

-- A row shows unless its feature is off: the visitors row while the server says nothing, Rare finds while the
-- switch rareShout is off, HUD size while hudSize or the quick menu it scales is off.
local function rowShown(key: string): boolean
	if key == "visitors" then
		return visitors ~= nil
	end
	if key == "hudSize" then
		return HudSize.ON() and LiveFlags.isOn(QUICK_FLAG)
	end
	if key == "rareShouts" then
		return LiveFlags.isOn(RARE_FLAG)
	end
	if key == "cameraMode" then
		return LiveFlags.isOn(CameraMode.FLAG)
	end
	if key == "hints" then
		return LiveFlags.isOn(HINTS_FLAG)
	end
	if key == "cameraTime" or key == "cameraZoom" then
		return CameraMode.lookShown()
	end
	if key == "ownerMode" or key == "ownerSpectate" then
		local flag = if key == "ownerMode"
			then OwnerModeRules.MODE_FLAG
			else OwnerModeRules.SPECTATE_FLAG
		return Players.LocalPlayer:GetAttribute(OwnerModeRules.OWNER_ATTRIBUTE) == true
			and LiveFlags.isOn(flag)
	end
	if key == "resetSave" then
		return resetRow()
	end
	if key == "song" then
		local view = music
		return LiveFlags.isOn(MUSIC_FLAG) and view ~= nil and #view.tracks > 0
	end
	return true
end

local ownerListeners: { (action: string, value: string) -> () } = {}

-- fn("mode", "on" | "off") or fn("spectate", a user id as text | "off") when the owner picks in his rows.
function SettingsCard.onOwner(fn: (action: string, value: string) -> ())
	table.insert(ownerListeners, fn)
end

local function fireMusic(action: string, value: any)
	for _, listener in musicListeners do
		task.spawn(listener, action, value)
	end
end

-- The song playing, from the music view (nil while quiet).
local function playingTrack(): MusicTrack?
	local view = music
	if view == nil or view.track == nil then
		return nil
	end
	for _, track in view.tracks do
		if track.id == view.track then
			return track
		end
	end
	return nil
end

local function songPicture(kind: string?): string
	return if kind == "xmas" then "BellsLitTree" else "Music"
end

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function words(name: string, parent: Instance, font: Enum.Font, colour: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = font
	label.TextColor3 = colour
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.AutomaticSize = Enum.AutomaticSize.X
	Kit.minText(label)
	label.Parent = parent
	return label
end

local function gradient(parent: Instance, top: Color3, bottom: Color3): UIGradient
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(top, bottom)
	g.Parent = parent
	return g
end

local function level(key: string): number
	if key == "cameraZoom" then
		return CameraMode.zoom()
	end
	return if key == "music" then current.music else current.sounds
end

local function setValue(key: string, value: any)
	local copy = table.clone(current) :: { [string]: any }
	copy[key] = value
	current = copy :: any
	local fn = changed
	if fn then
		fn(table.clone(current) :: any)
	end
end

-- A slider's new level: Zoom is camera mode's (never saved), the others the saved settings.
local function setLevel(key: string, value: number)
	if key == "cameraZoom" then
		CameraMode.setZoom(value)
		return
	end
	setValue(key, value)
end

local function usingGamepad(): boolean
	local last = UserInputService:GetLastInputType()
	return last.Name:sub(1, 7) == "Gamepad"
end

local redraw: () -> ()
local drawSongs: (p: any, s: any) -> ()

-- (switch padGuides, issue 3295) on a gamepad the D-pad's left and right move the selected slider a tenth
-- (SettingsRules.nudge) and the selection stays on it; the two arrows' pictures (UI/PadKey) sit under its ends while
-- it is selected. A still steps it a quarter as before.
local PAD_FLAG = "padGuides"
local PAD_KEY = 24 -- design px: an arrow's picture under a slider's end

local function padSlider(): boolean
	return LiveFlags.isOn(PAD_FLAG) and usingGamepad()
end

-- The whole slider takes the press: a touch or click jumps the bubble there and dragging moves it; a gamepad
-- press steps it a quarter, down to 0 and back up (SettingsRules.step).
local function wireSlider(row: Row, slider: TextButton, thumb: Frame)
	-- padGuides: the arrows' pictures, and left and right keep the selection here so the D-pad moves the bubble
	local keys: { Frame } = {}
	for index, key in { Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight } do
		local picture = PadKey.new(key, PAD_KEY, if index == 1 then "PadLess" else "PadMore")
		picture.AnchorPoint = Vector2.new(0.5, 0)
		picture.Position =
			UDim2.new(index - 1, if index == 1 then THUMB / 2 else -THUMB / 2, 0.5, THUMB / 2 - 4)
		picture.ZIndex = thumb.ZIndex + 1
		picture.Visible = false
		picture.Parent = slider
		table.insert(keys, picture)
	end
	local function syncPad()
		local on = padSlider()
		local selected = on and GuiService.SelectedObject == slider
		for _, picture in keys do
			picture.Visible = selected
		end
		slider.NextSelectionLeft = (if on then slider else nil) :: any
		slider.NextSelectionRight = (if on then slider else nil) :: any
	end
	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(syncPad)
	UserInputService.LastInputTypeChanged:Connect(syncPad)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. PAD_FLAG)
		:Connect(syncPad)
	syncPad()
	UserInputService.InputBegan:Connect(function(input: InputObject)
		local code = input.KeyCode
		if code ~= Enum.KeyCode.DPadLeft and code ~= Enum.KeyCode.DPadRight then
			return
		end
		if GuiService.SelectedObject ~= slider or not LiveFlags.isOn(PAD_FLAG) then
			return
		end
		local key = row.spec.key
		setLevel(
			key,
			SettingsRules.nudge(level(key), if code == Enum.KeyCode.DPadLeft then -1 else 1)
		)
		redraw()
	end)
	local dragging: InputObject? = nil
	local direction = -1 -- a gamepad press first turns a full slider down
	local function moveTo(x: number)
		local value = SettingsRules.fromPointer(
			x,
			slider.AbsolutePosition.X,
			slider.AbsoluteSize.X,
			thumb.AbsoluteSize.X
		)
		setLevel(row.spec.key, value)
		redraw()
	end
	slider.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			dragging = input
			moveTo(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		local active = dragging
		if active == nil then
			return
		end
		if input == active or input.UserInputType == Enum.UserInputType.MouseMovement then
			moveTo(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		local active = dragging
		if
			active ~= nil
			and (input == active or input.UserInputType == Enum.UserInputType.MouseButton1)
		then
			dragging = nil
		end
	end)
	slider.Activated:Connect(function()
		if usingGamepad() then
			local nextLevel, nextDirection = SettingsRules.step(level(row.spec.key), direction)
			direction = nextDirection
			setLevel(row.spec.key, nextLevel)
			redraw()
		end
	end)
end

local function buildRow(spec: RowSpec, parent: Instance, order: number): Row
	local holder: GuiObject
	if spec.kind == "toggle" or spec.kind == "action" then
		-- A switch row is pressable anywhere along its length (and the Reset save row, resetAnyone).
		local button = Instance.new("TextButton")
		button.Name = spec.key
		button.Text = ""
		button.AutoButtonColor = false
		button.BackgroundTransparency = 1
		button.Parent = parent
		holder = button
	else
		holder = frame(spec.key, parent)
	end
	holder.LayoutOrder = order

	local line = frame("Line", holder)
	line.BackgroundTransparency = 0
	line.BackgroundColor3 = Kit.line()
	line.Size = UDim2.new(1, 0, 0, 3)

	-- menuContrast3 (issue 1096): each row on its own white card with an ink edge, under the row's pieces
	local card = frame("RowCard", holder)
	card.ZIndex = 0
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = Kit.WHITE
	card.Position = UDim2.fromOffset(-8, 3)
	card.Size = UDim2.new(1, 16, 1, -6)
	card.Visible = false
	Kit.corner(card, UDim.new(0, 14))
	Kit.stroke(card, 3).Color = Kit.INK

	local iconBox = frame("IconBox", holder)
	iconBox.AnchorPoint = Vector2.new(0, 0.5)
	if spec.icon == "ResetMark" then
		ResetConfirm.mark(iconBox) -- (resetAnyone) drawn in code, as on its confirm
	else
		Icons.draw(if spec.icon == "Dice" then Icons.oddsIcon() else spec.icon, iconBox) -- the odds sign (oddsLook)
	end

	local block = frame("Words", holder)
	block.AnchorPoint = Vector2.new(0, 0.5)
	block.AutomaticSize = Enum.AutomaticSize.X -- its height is set in redraw, so the words sit centred in the row
	local blockList = Instance.new("UIListLayout")
	blockList.SortOrder = Enum.SortOrder.LayoutOrder
	blockList.Padding = UDim.new(0, 4)
	blockList.Parent = block
	local say = words("Say", block, Kit.FONT, Kit.INK)
	say.LayoutOrder = 1
	say.Text = spec.say
	local detail: TextLabel? = nil
	if spec.detail then
		local d = words("Detail", block, Kit.FONT, Kit.INK_SOFT)
		d.FontFace = Kit.BODY_FACE
		d.LayoutOrder = 2
		d.Text = spec.detail
		detail = d
	end

	local row: Row = {
		spec = spec,
		frame = holder,
		line = line,
		card = card,
		iconBox = iconBox,
		words = block,
		say = say,
		detail = detail,
	}

	if spec.kind == "slider" then
		local slider = Instance.new("TextButton")
		slider.Name = "Slider"
		slider.Text = ""
		slider.AutoButtonColor = false
		slider.BackgroundTransparency = 1
		slider.AnchorPoint = Vector2.new(1, 0.5)
		slider.Parent = holder
		local track = frame("Track", slider)
		track.AnchorPoint = Vector2.new(0, 0.5)
		track.Position = UDim2.fromScale(0, 0.5)
		track.Size = UDim2.new(1, 0, 0, TRACK_HEIGHT)
		track.BackgroundTransparency = 0
		track.BackgroundColor3 = TRACK
		track.ClipsDescendants = true
		Kit.corner(track, UDim.new(0.5, 0))
		Kit.stroke(track, 3)
		local fill = frame("Fill", track)
		fill.BackgroundTransparency = 0
		fill.BackgroundColor3 = Kit.WHITE
		gradient(fill, FILL_TOP, FILL_BOTTOM)
		Kit.corner(fill, UDim.new(0.5, 0)) -- round like its track: a corner never clips a child (issue 1062)
		local thumb = frame("Thumb", slider)
		thumb.AnchorPoint = Vector2.new(0.5, 0.5)
		thumb.Size = UDim2.fromOffset(THUMB, THUMB)
		thumb.BackgroundTransparency = 0
		thumb.BackgroundColor3 = Color3.fromHex("E8F7FF")
		Kit.corner(thumb, UDim.new(0.5, 0))
		Kit.stroke(thumb, 4)
		row.slider, row.fill, row.thumb = slider, fill, thumb
		wireSlider(row, slider, thumb)
	elseif spec.kind == "toggle" then
		local switch = frame("Switch", holder)
		switch.AnchorPoint = Vector2.new(1, 0.5)
		switch.BackgroundTransparency = 0
		switch.BackgroundColor3 = Kit.WHITE
		Kit.corner(switch, UDim.new(0.5, 0))
		Kit.stroke(switch, 4)
		local switchGradient = gradient(switch, OFF_TOP, OFF_BOTTOM)
		local word = words("Word", switch, Kit.FONT, Kit.INK)
		word.AnchorPoint = Vector2.new(0.5, 0.5)
		word.AutomaticSize = Enum.AutomaticSize.None
		word.TextXAlignment = Enum.TextXAlignment.Center
		word.Size = UDim2.fromScale(0.55, 1)
		local knob = frame("Knob", switch)
		knob.AnchorPoint = Vector2.new(0, 0.5)
		knob.BackgroundTransparency = 0
		knob.BackgroundColor3 = Kit.WHITE
		Kit.corner(knob, UDim.new(0.5, 0))
		Kit.stroke(knob, 3)
		row.switch, row.switchGradient, row.switchWord, row.knob =
			switch, switchGradient, word, knob
		local button = holder :: TextButton
		button.Activated:Connect(function()
			local key = spec.key
			if key == "visitors" then
				local now = visitors
				if now == nil then
					return
				end
				for _, listener in visitorListeners do
					task.spawn(listener, not now)
				end
				return
			end
			if key == "cameraMode" then
				CameraMode.set(not CameraMode.isOn())
				redraw()
				return
			end
			setValue(key, not toggleOn(key))
			redraw()
		end)
	elseif spec.kind == "choice" then
		local choices: { TextButton } = {}
		local gradients: { UIGradient } = {}
		for index, size in SettingsRules.HUD_SIZES do
			local choice = Instance.new("TextButton")
			choice.Name = `Size_{size}`
			choice.Text = ""
			choice.AutoButtonColor = true
			choice.AnchorPoint = Vector2.new(1, 0.5)
			choice.BackgroundColor3 = Kit.WHITE
			choice.Size = UDim2.fromOffset(CHOICE, CHOICE)
			choice:SetAttribute("Says", `HUD size: {size}`)
			Kit.corner(choice, UDim.new(0, 14))
			Kit.stroke(choice, 3)
			gradients[index] = gradient(choice, OFF_TOP, OFF_BOTTOM)
			local picture = frame("Picture", choice)
			picture.AnchorPoint = Vector2.new(0.5, 0.5)
			picture.Position = UDim2.fromScale(0.5, 0.5)
			local side = math.floor(CHOICE * CHOICE_PICTURE[size])
			picture.Size = UDim2.fromOffset(side, side)
			Icons.draw(spec.icon, picture)
			choice.Parent = holder
			choice.Activated:Connect(function()
				setValue("hudSize", size)
				redraw()
			end)
			choices[index] = choice
		end
		row.choices, row.choiceGradients = choices, gradients
	elseif spec.kind == "player" then
		local buttons: { TextButton } = {}
		local gradients: { UIGradient } = {}
		local looks = {
			{ name = "Shuffle", icon = "Shuffle", says = "Shuffle: a different song each time" },
			{ name = "Songs", icon = "Music", says = "Songs: pick a song" },
			{ name = "Skip", icon = "Skip", says = "Skip: the next song" },
		}
		for index, look in looks do
			local button = Instance.new("TextButton")
			button.Name = look.name
			button.Text = ""
			button.AutoButtonColor = true
			button.AnchorPoint = Vector2.new(1, 0.5)
			button.BackgroundColor3 = Kit.WHITE
			button.Size = UDim2.fromOffset(CHOICE, CHOICE)
			button:SetAttribute("Says", look.says)
			Kit.corner(button, UDim.new(0, 14))
			Kit.stroke(button, 3)
			gradients[index] = gradient(button, OFF_TOP, OFF_BOTTOM)
			local picture = frame("Picture", button)
			picture.AnchorPoint = Vector2.new(0.5, 0.5)
			picture.Position = UDim2.fromScale(0.5, 0.5)
			local side = math.floor(CHOICE * PLAYER_PICTURE)
			picture.Size = UDim2.fromOffset(side, side)
			Icons.draw(look.icon, picture)
			button.Parent = holder
			buttons[index] = button
		end
		buttons[1].Activated:Connect(function()
			local view = music
			if view then
				fireMusic("shuffle", not view.shuffle)
			end
		end)
		buttons[2].Activated:Connect(function()
			local p = parts
			if p then
				p.songList.Visible = not p.songList.Visible
				redraw()
			end
		end)
		buttons[3].Activated:Connect(function()
			fireMusic("skip", nil)
		end)
		row.player, row.playerGradients = buttons, gradients
	elseif spec.kind == "action" then
		-- (resetAnyone) a red pill that says Reset; the whole row opens the confirm, never a reset by itself
		local pill = frame("Pill", holder)
		pill.AnchorPoint = Vector2.new(1, 0.5)
		pill.BackgroundTransparency = 0
		pill.BackgroundColor3 = Kit.WHITE
		Kit.corner(pill, UDim.new(0.5, 0))
		Kit.stroke(pill, 4)
		gradient(pill, ResetConfirm.RED_TOP, ResetConfirm.RED_BOTTOM)
		local pillWords = Kit.outlined("Word", pill)
		pillWords.AutomaticSize = Enum.AutomaticSize.None
		pillWords.AnchorPoint = Vector2.new(0.5, 0.5)
		pillWords.Position = UDim2.fromScale(0.5, 0.5)
		pillWords.Size = UDim2.fromScale(1, 1)
		pillWords.Text = ResetConfirm.GO
		row.pill, row.pillWords = pill, pillWords
		local button = holder :: TextButton
		button:SetAttribute("Says", "Reset save: opens a check before anything is reset")
		button.Activated:Connect(function()
			if resetRow() then
				ResetConfirm.show()
			end
		end)
	elseif spec.kind == "info" then
		local check = frame("Check", holder)
		check.AnchorPoint = Vector2.new(1, 0.5)
		Icons.draw("Check", check)
		row.check = check
	end
	return row
end

local SONG_ROW = 64 -- design px: one song in the list, 48 real px at the smallest scale

-- (musicPlayer) The song list's rows: one per song that can play, the one playing in green. Built again only when
-- the songs change.
local drawnSongs = ""
drawSongs = function(p: Parts, s: Sizes)
	local view = music
	if view == nil or not LiveFlags.isOn(MUSIC_FLAG) then
		p.songList.Visible = false
		return
	end
	local key = ""
	for _, track in view.tracks do
		key ..= track.id .. ","
	end
	if key ~= drawnSongs then
		drawnSongs = key
		for _, child in p.songItems:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		for index, track in view.tracks do
			local item = Instance.new("TextButton")
			item.Name = track.id
			item.Text = ""
			item.AutoButtonColor = true
			item.LayoutOrder = index
			item.BackgroundColor3 = Kit.WHITE
			item.Size = UDim2.new(1, 0, 0, SONG_ROW)
			item:SetAttribute("Says", `Play {track.name}`)
			Kit.corner(item, UDim.new(0, 14))
			Kit.stroke(item, 3)
			gradient(item, OFF_TOP, OFF_BOTTOM)
			local picture = frame("Picture", item)
			picture.AnchorPoint = Vector2.new(0, 0.5)
			picture.Position = UDim2.new(0, 10, 0.5, 0)
			picture.Size = UDim2.fromOffset(SONG_ROW - 16, SONG_ROW - 16)
			Icons.draw(songPicture(track.kind), picture)
			local name = words("Name", item, Kit.FONT, Kit.INK)
			name.AutomaticSize = Enum.AutomaticSize.None
			name.AnchorPoint = Vector2.new(0, 0.5)
			name.Position = UDim2.new(0, SONG_ROW + 4, 0.5, 0)
			name.Size = UDim2.new(1, -SONG_ROW - 12, 0, s.label + 2)
			name.TextSize = s.label
			name.TextTruncate = Enum.TextTruncate.AtEnd
			name.Text = track.name
			local id = track.id
			item.Activated:Connect(function()
				fireMusic("pick", id)
				p.songList.Visible = false
				redraw()
			end)
			item.Parent = p.songItems
		end
	end
	for _, child in p.songItems:GetChildren() do
		if child:IsA("TextButton") then
			local found = child:FindFirstChildOfClass("UIGradient")
			if found then
				local g = found :: UIGradient
				g.Color = if child.Name == view.track
					then ColorSequence.new(GREEN_TOP, GREEN_BOTTOM)
					else ColorSequence.new(OFF_TOP, OFF_BOTTOM)
			end
		end
	end
	p.songItems.CanvasSize =
		UDim2.fromOffset(0, math.ceil(#view.tracks / 2) * (SONG_ROW + GRID_ROW_GAP))
end

-- (settingsDropdowns) The options of the Songs dropdown: Shuffle, then every song that can play.
local function songOptions(view: MusicView): { Dropdown.Option }
	local options: { Dropdown.Option } = { { id = "shuffle", text = "Shuffle", icon = "Shuffle" } }
	for _, track in view.tracks do
		table.insert(options, { id = track.id, text = track.name, icon = songPicture(track.kind) })
	end
	return options
end

local drawnDropSongs = ""

-- (ownerSpectate) Off, then every other player here by their display name.
local function spectateOptions(): { Dropdown.Option }
	local options: { Dropdown.Option } = { { id = OwnerModeRules.OFF_ID, text = "Off" } }
	for _, other in Players:GetPlayers() do
		if other ~= Players.LocalPlayer then
			table.insert(
				options,
				{ id = tostring(other.UserId), text = string.sub(other.DisplayName, 1, 18) }
			)
		end
	end
	return options
end

-- (settingsDropdowns) A row's dropdown: shown in place of its picture boxes while the switch is on, as wide as the row
-- leaves beside the row's name (and beside Skip on the Songs row), with the pick it shows kept up to date.
local function drawDrop(row: Row, s: Sizes, columnWidth: number, on: boolean)
	local drop = row.drop
	if drop == nil then
		return
	end
	drop.button.Visible = on
	-- the Songs row drops its word: the note picture and the song's name in the dropdown say it, and a song's name
	-- needs the room (issue 2514 had the same squeeze)
	local songs = row.player ~= nil
	row.words.Visible = not (on and songs)
	if not on then
		return
	end
	local beside = if songs then CHOICE + CHOICE_GAP else 0
	local say = if songs
		then 0
		else TextService:GetTextSize(row.spec.say, s.label, Kit.FONT, Vector2.new(1000, 100)).X
	local room = columnWidth - (s.icon + 14) - say - 20 - beside
	-- (settingsEdges, Derek 2026-12-16 on a PC: "some blanks space on left") the Songs row has no name, so on a wide
	-- row its dropdown stopped at DROP_WIDTH_SONGS and left a blank stretch after the note: it takes the whole room
	local most = if songs and LiveFlags.isOn(EDGE_FLAG)
		then math.max(room, DROP_MIN)
		elseif songs then DROP_WIDTH_SONGS
		else DROP_WIDTH
	local least = if LiveFlags.isOn(BIG_ROWS_FLAG) and Comfort.textScale() > 1
		then DROP_MIN_BIG
		else DROP_MIN
	drop.setSize(math.floor(math.clamp(room, least, math.max(least, most))), CHOICE, s.label - 2)
	drop.button.AnchorPoint = Vector2.new(1, 0.5)
	drop.button.Position = UDim2.new(1, -4 - beside, 0.5, 0)
	if row.spec.kind == "choice" then
		drop.setPicked(current.hudSize)
	elseif row.spec.key == "ownerMode" then
		drop.setPicked(
			if Players.LocalPlayer:GetAttribute(OwnerModeRules.MODE_ATTRIBUTE) == false
				then "off"
				else "on"
		)
	elseif row.spec.key == "ownerSpectate" then
		drop.setOptions(spectateOptions())
		drop.setPicked(OwnerModeRules.OFF_ID)
	elseif row.spec.kind == "pick" then
		drop.setPicked(CameraMode.time())
	else
		local view = music
		if view then
			local key = ""
			for _, track in view.tracks do
				key ..= track.id .. "|" .. track.name .. "|" .. track.kind .. ","
			end
			if key ~= drawnDropSongs then
				drawnDropSongs = key
				drop.setOptions(songOptions(view))
			end
			drop.setPicked(if view.shuffle then "shuffle" else view.track)
		end
	end
	drop.place()
end

redraw = function()
	local p = parts
	if p == nil then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	local grid = LiveFlags.isOn(GRID_FLAG)
	local width = math.min(
		Window.wide(if grid and not short then GRID_WIDTH else s.width, p.window),
		Kit.screenWidth(scale) - SCREEN_MARGIN
	)
	-- with the reset button on a short screen the card is taller: it sits a little higher, as the Helpers window does
	local extra = footReset() or feedbackOn
	Window.fit(p.window, width, s.band, s.title, s.badge, if short and extra then 8 else nil)

	local padding = p.pad
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0, s.padX), UDim.new(0, s.padX)
	padding.PaddingTop, padding.PaddingBottom = UDim.new(0, s.padY), UDim.new(0, s.padY + 6)
	local inner = width - 2 * s.padX
	-- (shortMenuFit) the grid scrolls on a short screen: its columns leave room for the bar and the cards' edges
	local scrolls = grid and short and LiveFlags.isOn(FIT_FLAG)
	-- (settingsEdges) and for the cards' whole overhang at both sides
	local edges = scrolls and LiveFlags.isOn(EDGE_FLAG)
	local scrollWidth = inner + s.padX - FIT_EDGE
	local gridInner = if edges
		then scrollWidth - EDGE_LEFT - EDGE_RIGHT
		elseif scrolls then inner - FIT_EDGE
		else inner
	p.gridPad.PaddingLeft = UDim.new(0, if edges then EDGE_LEFT else FIT_EDGE)
	local two = short or (grid and (gridInner - s.gap) / 2 >= GRID_MIN_COLUMN)
	local columnWidth = if two then (gridInner - s.gap) / 2 else gridInner
	p.columns[2].Visible = two
	for index, column in p.columns do
		column.Size = UDim2.fromOffset(columnWidth, 0)
		column.LayoutOrder = index
		column.Parent = if grid then p.grid else p.window.body
		p.columnLists[index].Padding = UDim.new(0, if grid then GRID_ROW_GAP else 0)
	end
	p.bodyList.FillDirection = if grid
		then Enum.FillDirection.Vertical
		else Enum.FillDirection.Horizontal
	p.bodyList.Padding = UDim.new(0, if grid then GRID_ROW_GAP + 4 else s.gap)
	p.grid.Visible = grid
	p.grid.Size = UDim2.fromOffset(gridInner, 0)
	p.grid.Parent = if scrolls then p.gridScroll else p.window.body
	p.gridScroll.Visible = scrolls
	p.footer.Size = UDim2.fromOffset(inner, 0)
	local rowCount = 0
	for _, row in p.rows do
		if rowShown(row.spec.key) then
			rowCount += 1
		end
	end
	local firstColumn = if grid and two then math.ceil(rowCount / 2) else SHORT_FIRST_COLUMN
	-- (resetAnyone) with an odd count the right column takes the extra row, so Reset save is the bottom right one
	if grid and two and resetRow() then
		firstColumn = math.floor(rowCount / 2)
	end
	-- (rareShout, issue 2057) a fourth row in a column on a short screen pushed Reset and Send feedback off a phone:
	-- the rows tighten to fit what three took
	local tallest = if two then math.max(firstColumn, rowCount - firstColumn) else rowCount
	local rowHeight = if short and tallest > SHORT_FIRST_COLUMN
		then math.max(TIGHT_ROW, math.floor(s.row * SHORT_FIRST_COLUMN / tallest))
		else s.row
	if edges then
		rowHeight = math.max(rowHeight, EDGE_ROW) -- (settingsEdges) the list scrolls: a row holds its controls
	end
	-- (roomFill, issue 3646) a grid that does not scroll spreads its rows over the room its tab group's frame (the
	-- whole room on a first open, or Profile's) leaves under them: as much more above, between and below the rows and
	-- the buttons, so no blank band shows under Reset
	local roomSpare = if RoomFill.on() and grid and not scrolls then RoomFill.spare(p.window) else 0
	local share = RoomFillRules.gap(roomSpare, tallest + 1, rowHeight)
	Window.filled(p.window, share * (tallest + 2))
	if share > 0 then
		for index in p.columns do
			p.columnLists[index].Padding = UDim.new(0, GRID_ROW_GAP + share)
		end
		p.bodyList.Padding = UDim.new(0, GRID_ROW_GAP + 4 + share)
		padding.PaddingTop, padding.PaddingBottom =
			UDim.new(0, s.padY + share), UDim.new(0, s.padY + 6 + share)
	end
	if scrolls then
		-- (shortMenuFit) all the rows' height: the window takes off what does not fit, and the list scrolls
		local rowsHeight = tallest * rowHeight + math.max(tallest - 1, 0) * GRID_ROW_GAP
		-- and never taller than the room under the top bar leaves after the band, the padding and the buttons, so
		-- the card fits even where the window does not shorten its list itself (windowRoom off)
		local camera = Workspace.CurrentCamera
		local listH = rowsHeight + 2 * FIT_EDGE
		if camera then
			local _, _, tiny = Kit.screenScale()
			local room = (camera.ViewportSize.Y - GuiService:GetGuiInset().Y - 8) / scale
			local band = if tiny then math.min(s.band, FIT_TINY_BAND) else s.band
			local buttons = if footReset() or feedbackOn then FIT_BUTTON + GRID_ROW_GAP + 4 else 0
			local taken = band + 2 * s.padY + 6 + buttons + FIT_OVERHANG
			listH = math.min(listH, math.max(rowHeight + 2 * FIT_EDGE, math.floor(room - taken)))
		end
		-- the scroll bar sits in the card's right padding, so the columns stay as wide as without the list
		p.gridScroll.Size = UDim2.fromOffset(scrollWidth, listH)
	end

	local inColumn = { 0, 0 }
	local shown = 0
	for _, row in p.rows do
		local visible = rowShown(row.spec.key)
		row.frame.Visible = visible
		if not visible then
			local drop = row.drop
			if drop and drop.isOpen() then
				drop.close() -- (cameraLook) camera mode ended with the Time of day list open
			end
			continue
		end
		shown += 1
		local columnIndex = if two and shown > firstColumn then 2 else 1
		row.frame.Parent = p.columns[columnIndex]
		inColumn[columnIndex] += 1
		local cards = LiveFlags.isOn(ROW_CARDS_FLAG)
		row.card.Visible = cards
		row.line.Visible = not cards and inColumn[columnIndex] > 1
		row.frame.Size = UDim2.new(1, 0, 0, rowHeight)
		row.iconBox.Size = UDim2.fromOffset(s.icon, s.icon)
		row.iconBox.Position = UDim2.new(0, 2, 0.5, 0)
		row.words.Position = UDim2.new(0, s.icon + 14, 0.5, 0)
		if row.spec.key == "hints" then
			-- (tipsOffer, issue 5194) the word its card uses
			row.say.Text = if LiveFlags.isOn("tipsOffer") then "Tips" else row.spec.say
		end
		row.say.TextSize = s.label
		row.say.Size = UDim2.fromOffset(0, s.label + 2)
		local detail = row.detail
		local blockHeight = s.label + 2
		-- (settingsEdges) a second line with no words (shortText drops it) takes no room: the name sits centred
		local blank = detail ~= nil and detail.Text == "" and LiveFlags.isOn(EDGE_FLAG)
		if detail then
			detail.Visible = not blank
			detail.TextSize = s.detail
			detail.Size = UDim2.fromOffset(0, s.detail + 2)
			if not blank then
				blockHeight += 4 + s.detail + 2
			end
		end
		row.words.Size = UDim2.fromOffset(0, blockHeight)
		if row.spec.kind == "toggle" then
			-- (bigTextRows) with Roblox's bigger text the words stop at the switch: UI/TextRoom sizes them to this box
			local held = LiveFlags.isOn(BIG_ROWS_FLAG) and Comfort.textScale() > 1
			row.words.AutomaticSize = if held then Enum.AutomaticSize.None else Enum.AutomaticSize.X
			if held then
				row.words.Size =
					UDim2.new(1, -(s.icon + 14 + s.switchW + 4 + WORDS_GAP), 0, blockHeight)
			end
		end
		local slider, fill, thumb = row.slider, row.fill, row.thumb
		if slider and fill and thumb then
			local left = s.icon + 14 + (if grid then GRID_SLIDER_LABEL else s.sliderLabel)
			slider.Position = UDim2.new(1, -4, 0.5, 0)
			slider.Size = UDim2.new(1, -left - 4, 0, SLIDER_TOUCH)
			local value = level(row.spec.key)
			-- the bubble's middle travels from THUMB / 2 to the width less THUMB / 2 (SettingsRules.thumbCentre)
			thumb.Position = UDim2.new(value, THUMB / 2 - THUMB * value, 0.5, 0)
			fill.Size = UDim2.new(value, THUMB / 2 - THUMB * value, 1, 0)
		end
		local switch, switchGradient, word, knob =
			row.switch, row.switchGradient, row.switchWord, row.knob
		if switch and switchGradient and word and knob then
			local on = toggleOn(row.spec.key)
			switch.Size = UDim2.fromOffset(s.switchW, s.switchH)
			switch.Position = UDim2.new(1, -4, 0.5, 0)
			switchGradient.Color = if on
				then ColorSequence.new(GREEN_TOP, GREEN_BOTTOM)
				else ColorSequence.new(OFF_TOP, OFF_BOTTOM)
			word.Text = if on then "On" else "Off"
			-- (textSizeFit, issue 2982) as big as the player's text size asks, while the switch's round end holds it
			word.TextSize = Kit.pillText(19, s.switchH, 3)
			-- (textSizeFit) a bigger word steps a little in from the round end
			local nudge = math.min(Kit.textGrow(19), 3)
			word.Position =
				UDim2.new(if on then 0.32 else 0.68, if on then nudge else -nudge, 0.5, 0)
			knob.Size = UDim2.fromOffset(s.knob, s.knob)
			knob.Position = if on
				then UDim2.new(1, -s.knob - 3, 0.5, 0)
				else UDim2.new(0, 3, 0.5, 0)
		end
		local dropOn = LiveFlags.isOn(DROP_FLAG)
		drawDrop(row, s, columnWidth, dropOn or row.spec.kind == "pick") -- (cameraLook) always a dropdown
		local choices, choiceGradients = row.choices, row.choiceGradients
		if choices and choiceGradients then
			local count = #choices
			for index, choice in choices do
				choice.Visible = not dropOn
				local picked = SettingsRules.HUD_SIZES[index] == current.hudSize
				choice.Position = UDim2.new(1, -4 - (count - index) * (CHOICE + CHOICE_GAP), 0.5, 0)
				choiceGradients[index].Color = if picked
					then ColorSequence.new(GREEN_TOP, GREEN_BOTTOM)
					else ColorSequence.new(OFF_TOP, OFF_BOTTOM)
				local edge = choice:FindFirstChildOfClass("UIStroke") :: UIStroke?
				if edge then
					edge.Thickness = if picked then 4 else 3
				end
			end
		end
		local player, playerGradients = row.player, row.playerGradients
		if player and playerGradients then
			local view = music
			local count = #player
			for index, button in player do
				button.Position = UDim2.new(1, -4 - (count - index) * (CHOICE + CHOICE_GAP), 0.5, 0)
				button.Visible = not dropOn or index == count -- Skip stays beside the dropdown
				local lit = (index == 1 and view ~= nil and view.shuffle)
					or (index == 2 and p.songList.Visible)
				playerGradients[index].Color = if lit
					then ColorSequence.new(GREEN_TOP, GREEN_BOTTOM)
					else ColorSequence.new(OFF_TOP, OFF_BOTTOM)
			end
			local playing = playingTrack()
			local kind = if playing then playing.kind else nil
			if kind ~= songKind then
				songKind = kind
				local picture = player[2]:FindFirstChild("Picture")
				if picture and picture:IsA("GuiObject") then
					Icons.draw(songPicture(kind), picture :: GuiObject)
				end
			end
		end
		local pill, pillWords = row.pill, row.pillWords
		if pill and pillWords then
			pill.Size = UDim2.fromOffset(s.switchW + 18, s.switchH)
			pill.Position = UDim2.new(1, -4, 0.5, 0)
			pillWords.TextSize = Kit.pillText(21, s.switchH, 3)
			if select(2, Kit.screenScale()) then
				Kit.keepSmall(pillWords, 21) -- (bigTextTrue, issue 4512) a phone's pill is as wide as the switches
			end
		end
		local check = row.check
		if check then
			check.Size = UDim2.fromOffset(s.icon, s.icon)
			-- (settingsEdges) under the middle of the switches above it, not a little left of their right end
			check.Position = if LiveFlags.isOn(EDGE_FLAG)
				then UDim2.new(1, -4 - (s.switchW - s.icon) / 2, 0.5, 0)
				else UDim2.new(1, -14, 0.5, 0)
		end
	end
	drawSongs(p, s)
	local buttonH = if short then 60 else 64 -- 44 real px at the smallest scale
	local foot = footReset()
	p.footer.Visible = grid and (foot or feedbackOn)
	ResetConfirm.layout(short)
	if not resetRow() and ResetConfirm.isOpen() then
		ResetConfirm.hide() -- (resetAnyone) the switch or the server's say went off with the confirm open
	end
	if grid then
		-- settingsGrid: one row along the bottom, each button half of it (all of it when it is alone)
		local both = foot and feedbackOn
		local half = if both then (inner - s.gap) / 2 else inner
		p.feedback.Parent = p.footer
		p.reset.Parent = p.footer
		p.feedback.Size = UDim2.fromOffset(half, buttonH)
		p.reset.Size = UDim2.fromOffset(half, buttonH)
	else
		-- the reset button goes under the shorter column, so it never pushes the window off a short screen
		p.reset.Parent = p.columns[if short then 2 else 1]
		p.reset.Size = UDim2.new(1, 0, 0, buttonH)
		-- with both buttons on a short screen, feedback goes under the first column and reset under the second, so
		-- neither column runs off a small phone (Visitors, Send feedback and Reset all shown on a dev server)
		p.feedback.Parent = p.columns[if short and not foot then 2 else 1]
		p.feedback.Size = UDim2.new(1, 0, 0, buttonH)
	end
	p.reset.Visible = foot
	p.feedback.Visible = feedbackOn
	local done = feedbackSent >= feedbackMax
	p.feedback.Text = if done
		then FEEDBACK_DONE
		elseif feedbackSent > 0 then FEEDBACK_MORE
		else FEEDBACK_TEXT
	p.feedback.Active = not done
	p.feedback.AutoButtonColor = not done
	-- (feedbackSendPics, issue 4268, off by default) a pencil on Send feedback, where the button holds it and its words
	if LiveFlags.isOn("feedbackSendPics") then
		local side = ButtonPic.side(buttonH)
		local wide = p.feedback.Size.X.Offset
		local fits = wide == 0
			or wide >= ButtonPic.width(p.feedback.Text, p.feedback.TextSize, side)
		ButtonPic.set(p.feedback, if fits then "Pencil" else nil, side)
	end
end

-- The server's CanResetSave: whether the "Reset my game" button shows (issue 1037).
function SettingsCard.setCanReset(allowed: boolean)
	canReset = allowed
	redraw()
	local p = parts
	if p then
		if not allowed then
			armedAt = nil
			p.reset.Text = RESET_TEXT
		end
	end
end

-- Whether "Send feedback" shows (switch feedback), how many were sent this visit, and the most a visit allows.
function SettingsCard.setFeedback(on: boolean, sent: number, most: number)
	feedbackOn, feedbackSent, feedbackMax = on, sent, most
	redraw()
end

-- fn() when "Send feedback" is pressed (the UI opens the Feedback card).
function SettingsCard.onFeedback(fn: () -> ())
	table.insert(feedbackListeners, fn)
end

-- fn() when "Reset my game" is pressed twice, or (resetAnyone) the confirm's Reset is.
function SettingsCard.onReset(fn: () -> ())
	table.insert(resetListeners, fn)
end

-- (resetAnyone) Opens or closes the Reset save confirm (its row does this; the UI gate's ResetAnyone scene too).
function SettingsCard.showResetConfirm(open: boolean)
	if open and resetRow() then
		redraw()
		ResetConfirm.show()
	else
		ResetConfirm.hide()
	end
end

-- The server's VisitorsAllowed (nil hides the row).
function SettingsCard.setVisitors(allowed: boolean?)
	visitors = allowed
	redraw()
end

-- fn(allowed) when the visitors switch is pressed; the switch waits for setVisitors.
function SettingsCard.onVisitors(fn: (allowed: boolean) -> ())
	table.insert(visitorListeners, fn)
end

-- (musicPlayer) What Audio says is playing: the song, shuffle and the songs that can play.
function SettingsCard.setMusic(view: MusicView?)
	music = view
	redraw()
end

-- Opens or closes the song list (the Songs button does this; the UI gate's MusicPlayer scene calls it too).
function SettingsCard.showSongList(open: boolean)
	local p = parts
	if p and LiveFlags.isOn(DROP_FLAG) then
		SettingsCard.showDropList("song", open) -- (settingsDropdowns) the Songs dropdown's list instead
		return
	end
	if p then
		p.songList.Visible = open
		redraw()
	end
end

-- (settingsDropdowns) Opens or closes a row's dropdown list ("hudSize" or "song"); a tap on the dropdown does this, the
-- UI gate's Dropdowns scenes call it too.
function SettingsCard.showDropList(key: string, open: boolean)
	local p = parts
	if p == nil then
		return
	end
	for _, row in p.rows do
		local drop = row.drop
		if drop and row.spec.key == key then
			if open then
				redraw()
				drop.open()
			else
				drop.close()
			end
		end
	end
end

-- fn(action, value) when a music button is pressed: "shuffle" (true or false), "skip" (nil) or "pick" (a song id).
function SettingsCard.onMusic(fn: (action: string, value: any) -> ())
	table.insert(musicListeners, fn)
end

function SettingsCard.show(settings: Settings)
	current = table.clone(settings) :: any
	redraw()
end

-- (tipsOffer, issue 5194) Changes one setting as a tap on its row would: drawn here, applied and saved.
function SettingsCard.set(key: string, value: any)
	setValue(key, value)
	redraw()
end

function SettingsCard.build(root: Instance, onChange: (Settings) -> ()): Frame
	changed = onChange
	local window = Window.new("Settings", "Settings", "Gear", root)

	-- (musicPlayer) the song list, over the whole card while open; only a tap on the Songs button opens it
	local songList = frame("SongList", window.card)
	songList.Visible = false
	songList.ZIndex = 20
	songList.Size = UDim2.fromScale(1, 1)
	songList.BackgroundTransparency = 0
	songList.BackgroundColor3 = Kit.CREAM
	Kit.corner(songList, UDim.new(0, 26)) -- the card's own corner, so no square edge shows past it
	Kit.stroke(songList, 4).Color = Kit.INK
	local listClose = Instance.new("TextButton")
	listClose.Name = "Close"
	listClose.Text = "X"
	listClose.Font = Kit.FONT
	listClose.TextSize = 30
	listClose.TextColor3 = Kit.WHITE
	listClose.TextStrokeColor3 = Kit.INK
	listClose.TextStrokeTransparency = 0
	listClose.AnchorPoint = Vector2.new(1, 0)
	listClose.Position = UDim2.new(1, -12, 0, 8)
	listClose.Size = UDim2.fromOffset(60, 60)
	listClose.BackgroundColor3 = Kit.WHITE
	listClose:SetAttribute("Says", "Close the song list")
	Kit.corner(listClose, UDim.new(0.5, 0))
	Kit.stroke(listClose, 3)
	gradient(listClose, RESET_TOP, RESET_BOTTOM)
	listClose.Parent = songList
	local songItems = Instance.new("ScrollingFrame")
	songItems.Name = "Songs"
	songItems.BackgroundTransparency = 1
	songItems.BorderSizePixel = 0
	songItems.ScrollBarThickness = 8
	songItems.ScrollingDirection = Enum.ScrollingDirection.Y
	-- two songs a row, beside the X, so all six show at once on a phone held sideways
	songItems.Position = UDim2.fromOffset(12, 10)
	songItems.Size = UDim2.new(1, -96, 1, -20)
	songItems.Parent = songList
	local itemsList = Instance.new("UIGridLayout")
	itemsList.SortOrder = Enum.SortOrder.LayoutOrder
	itemsList.CellPadding = UDim2.fromOffset(GRID_ROW_GAP, GRID_ROW_GAP)
	itemsList.CellSize = UDim2.new(0.5, -GRID_ROW_GAP, 0, SONG_ROW)
	itemsList.Parent = songItems
	local itemsPad = Instance.new("UIPadding")
	itemsPad.PaddingLeft, itemsPad.PaddingRight = UDim.new(0, 6), UDim.new(0, 14)
	itemsPad.PaddingTop = UDim.new(0, 4)
	itemsPad.Parent = songItems
	listClose.Activated:Connect(function()
		songList.Visible = false
		redraw()
	end)

	window.close.Activated:Connect(function()
		window.layer.Visible = false
		songList.Visible = false
	end)
	-- (resetAnyone) the Reset save confirm, over the whole card like the song list; hidden until its row is tapped
	local resetPanel = ResetConfirm.build(window.card)
	-- (menuTidy, issue 4372) the window's X stands whole over the confirm: an iPad showed half of it, a phone none
	local closeZ = window.close.ZIndex
	resetPanel:GetPropertyChangedSignal("Visible"):Connect(function()
		window.close.ZIndex = if resetPanel.Visible and LiveFlags.isOn("menuTidy")
			then resetPanel.ZIndex + 1
			else closeZ
	end)
	ResetConfirm.onConfirm(function()
		if resetRow() then
			for _, listener in resetListeners do
				task.spawn(listener)
			end
		end
	end)
	-- (roomFill) the room its tab group's frame leaves changed: the rows spread over it
	RoomFill.onFill(window, function()
		if window.layer.Visible and RoomFill.on() then
			redraw()
		end
	end)
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		local p = parts
		if not window.layer.Visible then
			ResetConfirm.hide() -- (resetAnyone) the confirm never waits behind a closed window
		end
		if p and not window.layer.Visible then
			for _, row in p.rows do
				local drop = row.drop
				if drop then
					drop.close()
				end
			end
		end
	end)

	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	local columnsList = Instance.new("UIListLayout")
	columnsList.FillDirection = Enum.FillDirection.Horizontal
	columnsList.SortOrder = Enum.SortOrder.LayoutOrder
	columnsList.Padding = UDim.new(0, SIZES.full.gap)
	columnsList.Parent = window.body

	-- settingsGrid: the columns side by side in the grid, and the footer under it
	local grid = frame("Grid", window.body)
	grid.AutomaticSize = Enum.AutomaticSize.Y
	grid.LayoutOrder = 1
	grid.Visible = false
	local gridList = Instance.new("UIListLayout")
	gridList.FillDirection = Enum.FillDirection.Horizontal
	gridList.SortOrder = Enum.SortOrder.LayoutOrder
	gridList.Padding = UDim.new(0, SIZES.full.gap)
	gridList.Parent = grid
	-- (shortMenuFit) the list the grid sits in on a short screen; its height is set in redraw
	local gridScroll = Instance.new("ScrollingFrame")
	gridScroll.Name = "GridScroll"
	gridScroll.BackgroundTransparency = 1
	gridScroll.BorderSizePixel = 0
	gridScroll.LayoutOrder = 1
	gridScroll.Visible = false
	gridScroll.ScrollBarThickness = FIT_BAR
	gridScroll.ScrollBarImageColor3 = Kit.INK
	gridScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	gridScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	gridScroll.CanvasSize = UDim2.new()
	gridScroll.Parent = window.body
	local gridScrollPad = Instance.new("UIPadding")
	gridScrollPad.PaddingTop, gridScrollPad.PaddingBottom =
		UDim.new(0, FIT_EDGE), UDim.new(0, FIT_EDGE)
	gridScrollPad.PaddingLeft = UDim.new(0, FIT_EDGE)
	gridScrollPad.Parent = gridScroll
	local footer = frame("Footer", window.body)
	footer.AutomaticSize = Enum.AutomaticSize.Y
	footer.LayoutOrder = 3
	footer.Visible = false
	local footerList = Instance.new("UIListLayout")
	footerList.FillDirection = Enum.FillDirection.Horizontal
	footerList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	footerList.SortOrder = Enum.SortOrder.LayoutOrder
	footerList.Padding = UDim.new(0, SIZES.full.gap)
	footerList.Parent = footer

	local columns: { Frame } = {}
	local columnLists: { UIListLayout } = {}
	for index = 1, 2 do
		local column = frame(`Column{index}`, window.body)
		column.AutomaticSize = Enum.AutomaticSize.Y
		local list = Instance.new("UIListLayout")
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Parent = column
		columns[index] = column
		columnLists[index] = list
	end

	local rows: { Row } = {}
	for index, spec in ROWS do
		rows[index] = buildRow(spec, columns[1], index)
	end
	-- (settingsDropdowns) HUD size and Songs get a dropdown each; its list draws over the whole card. (shortMenuFit) It
	-- sits in a layer as big as the card, so a list opened low never makes the card itself taller (the card sizes to
	-- its children, and a taller card shortened the scrolling rows under the open list).
	local dropLayer = frame("DropLayer", window.card)
	dropLayer.Size = UDim2.fromScale(1, 1)
	dropLayer.ZIndex = 30
	for _, row in rows do
		if row.spec.kind == "choice" then
			local drop = Dropdown.new("HudSizeDrop", row.frame, dropLayer, function(id: string)
				setValue("hudSize", id)
				redraw()
			end)
			local options: { Dropdown.Option } = {}
			for _, size in SettingsRules.HUD_SIZES do
				table.insert(options, {
					id = size,
					text = HUD_SIZE_WORDS[size] or size,
					icon = row.spec.icon,
					iconScale = CHOICE_PICTURE[size] / CHOICE_PICTURE.large,
				})
			end
			drop.setOptions(options)
			drop.button.Visible = false
			row.drop = drop
		elseif row.spec.key == "ownerMode" or row.spec.key == "ownerSpectate" then
			local key = row.spec.key
			local drop = Dropdown.new(key .. "Drop", row.frame, dropLayer, function(id: string)
				for _, listener in ownerListeners do
					task.spawn(listener, if key == "ownerMode" then "mode" else "spectate", id)
				end
				redraw()
			end)
			drop.setOptions(
				if key == "ownerMode" then OwnerModeRules.MODE_OPTIONS :: any else spectateOptions()
			)
			drop.button.Visible = false
			row.drop = drop
		elseif row.spec.kind == "pick" then
			-- (cameraLook) Time of day: the game's own sky, or a lock for the shot
			local drop = Dropdown.new("CameraTimeDrop", row.frame, dropLayer, function(id: string)
				CameraMode.setTime(id)
				redraw()
			end)
			local options: { Dropdown.Option } = {}
			for _, time in CameraLookRules.TIMES do
				table.insert(options, {
					id = time,
					text = CameraLookRules.WORDS[time],
					icon = CameraLookRules.ICONS[time],
				})
			end
			drop.setOptions(options)
			drop.button.Visible = false
			row.drop = drop
		elseif row.spec.kind == "player" then
			local drop = Dropdown.new("SongsDrop", row.frame, dropLayer, function(id: string)
				if id == "shuffle" then
					fireMusic("shuffle", true)
				else
					fireMusic("pick", id)
				end
			end)
			drop.button.Visible = false
			row.drop = drop
		end
	end

	local reset = Window.button("Reset", RESET_TEXT, columns[1], RESET_TOP, RESET_BOTTOM)
	reset.LayoutOrder = 999
	reset.TextSize = 22
	reset.Visible = false
	reset:SetAttribute("Says", "Reset my game: wipes the save and starts again from the beginning")
	reset.Activated:Connect(function()
		local at = armedAt
		if at and os.clock() - at <= ARM_SECONDS then
			armedAt = nil
			reset.Text = "Resetting..."
			for _, listener in resetListeners do
				task.spawn(listener)
			end
			-- the server kicks to rejoin; if it refused, the button reads as before (Review-QA on #1056)
			task.delay(ARM_SECONDS * 2, function()
				if reset.Parent and armedAt == nil then
					reset.Text = RESET_TEXT
				end
			end)
			return
		end
		local mine = os.clock()
		armedAt = mine
		reset.Text = DeviceWords.say(RESET_SURE) -- (deviceWords) Press again on a controller, Click with a mouse
		task.delay(ARM_SECONDS, function()
			if armedAt == mine then
				armedAt = nil
				reset.Text = RESET_TEXT
			end
		end)
	end)

	local feedback =
		Window.button("Feedback", FEEDBACK_TEXT, columns[1], FEEDBACK_TOP, FEEDBACK_BOTTOM)
	feedback.LayoutOrder = 998
	feedback.TextSize = 22
	feedback.Visible = false
	feedback:SetAttribute("Says", "Send feedback: tell us what you think")
	feedback.Activated:Connect(function()
		if feedbackSent >= feedbackMax then
			return
		end
		for _, listener in feedbackListeners do
			task.spawn(listener)
		end
	end)

	parts = {
		window = window,
		pad = pad,
		columns = columns,
		columnLists = columnLists,
		bodyList = columnsList,
		grid = grid,
		gridScroll = gridScroll,
		gridPad = gridScrollPad,
		footer = footer,
		rows = rows,
		reset = reset,
		feedback = feedback,
		songList = songList,
		songItems = songItems,
	}
	Window.onTextSize(window.layer, redraw)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. ROW_CARDS_FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. GRID_FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. QUICK_FLAG)
		:Connect(redraw)
	HudSize.onChanged(redraw) -- (hudSize) the switch
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. RARE_FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. MUSIC_FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. DROP_FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FIT_FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. EDGE_FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. ANYONE_FLAG)
		:Connect(redraw)
	-- (settingsEdges) a second line that loses or gets back its words (the switch shortText) moves its row's name
	for _, row in rows do
		local detail = row.detail
		if detail then
			local had = detail.Text == ""
			detail:GetPropertyChangedSignal("Text"):Connect(function()
				local blank = detail.Text == ""
				if blank ~= had then
					had = blank
					redraw()
				end
			end)
		end
	end
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CameraMode.FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. HINTS_FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CameraMode.LOOK_FLAG)
		:Connect(redraw)
	CameraMode.onChanged(function()
		redraw()
	end)
	-- (ownerMode, ownerSpectate) the owner's rows follow his attributes, the switches and who is here
	local me = Players.LocalPlayer
	me:GetAttributeChangedSignal(OwnerModeRules.OWNER_ATTRIBUTE):Connect(redraw)
	me:GetAttributeChangedSignal(OwnerModeRules.MODE_ATTRIBUTE):Connect(redraw)
	Players.PlayerAdded:Connect(function()
		redraw()
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(redraw)
	end)
	for _, flag in { OwnerModeRules.MODE_FLAG, OwnerModeRules.SPECTATE_FLAG, "tipsOffer" } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(redraw)
	end
	-- (shortMenuFit) the window shortens its rows' list and settles its scale after a list opened: the open list and
	-- its sink are placed again, so they keep to the card
	local function placeDrops()
		if not LiveFlags.isOn(FIT_FLAG) then
			return
		end
		for _, row in rows do
			local drop = row.drop
			if drop and drop.isOpen() then
				drop.place()
			end
		end
	end
	window.scale:GetPropertyChangedSignal("Scale"):Connect(placeDrops)
	window.card:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeDrops)
	-- (shortMenuFit) an open dropdown's list stays where it opened, so scrolling the rows closes it
	gridScroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		for _, row in rows do
			local drop = row.drop
			if drop and drop.isOpen() then
				drop.close()
			end
		end
	end)
	redraw()
	return window.layer
end

return SettingsCard
