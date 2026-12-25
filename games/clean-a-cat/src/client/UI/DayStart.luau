--!strict
-- DayStart: the quick banner at the top middle when a new day event starts (switch dayStart, issue 3948). Derek,
-- 2026-12-22: "maybe a little quick banner middle top of screen when new event starts becaues i ddin't really notice
-- it makes it not 2 annoying but noticable". Before it, the start was a few small white words for 4 seconds.
-- A white pill with an ink edge (AwayTop's look, so it does not read as a button): the event's picture on a sky
-- blue round, "Lucky Day started!" and a few words of what it does. It slides down, stays SHOW_SECONDS and slides back up,
-- once per event, takes no taps and says it with one soft chime. It stands in Roblox's top bar row in the place of the
-- day event's own line, which is there again when it leaves, so the player sees where the event lives; with no room
-- in that row it hangs under it. UI/DayBanner decides when it may show and where.
--
--   DayStart.play(root, id)          starts it for that event; built on first use, so with the switch off nothing is
--   DayStart.stop()                  puts it away at once (a window opened over it)
--   DayStart.showing()               true from the first slide to the end of the last
--   DayStart.place(spot)             called each frame while it shows; true when it stands in the top bar row
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DayViewRules = require(Shared:WaitForChild("DayViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local DayStart = {}

local SHOW_SECONDS = 5 -- the whole stay, both slides included
local IN_SECONDS, OUT_SECONDS = 0.35, 0.2
local CUE = "visitorChime" -- the soft chime of a special customer

local HIGH = 50 -- design px, the pill
local EDGE = 3 -- its ink edge
local BADGE = 40 -- the round behind the picture
local SKY = Color3.fromHex("8CC8F0") -- the Build tiles' sky blue: gold coins, the pink bow and the hammer all stand out
local PIC = 32
local LEFT, GAP, RIGHT = 5, 8, 18 -- room before the round, beside it and after the words
local TITLE, SAYS = 22, 19 -- text sizes; 19 is the screens' floor
local TITLE_ROW, SAYS_ROW = 24, 20
local ROOM = 1.2 -- the words' box against TextService's width: a phone's font draws a little wider

export type Spot = {
	scale: number, -- the HUD's screen scale
	bar: number?, -- real px: the top bar row's height, nil with no row to stand in
	left: number, -- screen px: where Roblox's own buttons end
	right: number, -- screen px: where the round pictures start
	below: number, -- real px from the root's top, when the row has no room
}

type Pieces = {
	holder: Frame,
	scale: UIScale,
	body: Frame,
	pic: Frame,
	title: TextLabel,
	says: TextLabel,
}

local pieces: Pieces? = nil
local endsAt = 0
local up = false
local leaving = false
local tween: Tween? = nil

local AWAY = UDim2.fromScale(0, -2.2) -- the body's place above the screen's edge

local function words(name: string, parent: Instance, y: number, high: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.INK
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Position = UDim2.fromOffset(LEFT + BADGE + GAP, y)
	label.Size = UDim2.fromOffset(0, high)
	label.ZIndex = 8
	label.Parent = parent
	return label
end

local function build(root: Instance): Pieces
	local holder = Instance.new("Frame")
	holder.Name = "DayStart"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.ZIndex = 7
	holder.Visible = false
	local scale = Instance.new("UIScale")
	scale.Parent = holder
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundColor3 = Kit.WHITE
	body.Size = UDim2.fromScale(1, 1)
	body.ZIndex = 7
	body.Parent = holder
	Kit.corner(body, UDim.new(0.5, 0))
	Kit.stroke(body, EDGE).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local badge = Instance.new("Frame")
	badge.Name = "Badge"
	badge.BackgroundColor3 = SKY
	badge.Position = UDim2.fromOffset(LEFT, (HIGH - BADGE) / 2)
	badge.Size = UDim2.fromOffset(BADGE, BADGE)
	badge.ZIndex = 8
	badge.Parent = body
	Kit.corner(badge, UDim.new(0.5, 0))
	Kit.stroke(badge, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local pic = Instance.new("Frame")
	pic.Name = "Pic"
	pic.BackgroundTransparency = 1
	pic.AnchorPoint = Vector2.new(0.5, 0.5)
	pic.Position = UDim2.fromScale(0.5, 0.5)
	pic.Size = UDim2.fromOffset(PIC, PIC)
	pic.ZIndex = 9
	pic.Parent = badge
	local top = (HIGH - TITLE_ROW - SAYS_ROW) / 2
	local title = words("Title", body, top, TITLE_ROW)
	local says = words("Says", body, top + TITLE_ROW, SAYS_ROW)
	says.TextColor3 = Kit.INK_SOFT
	holder.Parent = root
	return { holder = holder, scale = scale, body = body, pic = pic, title = title, says = says }
end

local function wide(text: string, size: number): number
	local drawn = TextService:GetTextSize(text, size, Kit.FONT, Vector2.new(10000, 1000)).X
	-- (bigTextSpots, issue 4473) the rows do not grow with the player's text size, so the words cannot either
	local grown = if LiveFlags.isOn("bigTextSpots") then 1 else Comfort.textScale(size)
	return math.ceil(drawn * ROOM * grown) + 4
end

local function slide(p: Pieces, to: UDim2, info: TweenInfo)
	if tween then
		tween:Cancel()
	end
	if Comfort.reducedMotion() then
		p.body.Position = to
		return
	end
	local made = TweenService:Create(p.body, info, { Position = to })
	tween = made
	made:Play()
end

-- Audio is required on the first chime, as GlobeOpen does: the UI modules load before it.
local function chime()
	local client = (script.Parent :: Instance).Parent
	local audio = if client then client:FindFirstChild("Audio") else nil
	if audio == nil or not audio:IsA("ModuleScript") then
		return
	end
	local ok, Audio = pcall(require, audio)
	if ok and type(Audio) == "table" and type((Audio :: any).play) == "function" then
		(Audio :: any).play(CUE)
	end
end

function DayStart.play(root: Instance, id: string)
	local title, says, picture = DayViewRules.hello(id)
	if title == nil or says == nil then
		return
	end
	local p = pieces
	if p == nil or p.holder.Parent == nil then
		p = build(root)
		pieces = p
	end
	local made = p :: Pieces
	made.title.Text = title
	made.says.Text = says
	if picture then
		Icons.draw(picture, made.pic)
	end
	local across = math.max(wide(title, TITLE), wide(says, SAYS))
	made.title.Size = UDim2.fromOffset(across, TITLE_ROW)
	made.says.Size = UDim2.fromOffset(across, SAYS_ROW)
	Kit.shrinkToFit(made.title, TITLE)
	Kit.shrinkToFit(made.says, SAYS)
	made.holder.Size = UDim2.fromOffset(LEFT + BADGE + GAP + across + RIGHT, HIGH)
	up, leaving = true, false
	endsAt = os.clock() + SHOW_SECONDS
	made.body.Position = AWAY
	slide(
		made,
		UDim2.fromScale(0, 0),
		TweenInfo.new(IN_SECONDS, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	)
	chime()
end

function DayStart.stop()
	up = false
	if tween then
		tween:Cancel()
		tween = nil
	end
	if pieces then
		pieces.holder.Visible = false
	end
end

function DayStart.showing(): boolean
	return up
end

function DayStart.place(spot: Spot): boolean
	local p = pieces
	if not up or p == nil then
		return false
	end
	local now = os.clock()
	if now >= endsAt then
		DayStart.stop()
		return false
	end
	if not leaving and now >= endsAt - OUT_SECONDS then
		leaving = true
		slide(p, AWAY, TweenInfo.new(OUT_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.In))
	end
	local root = p.holder.Parent :: GuiObject
	local s = spot.scale
	local half = (p.holder.Size.X.Offset / 2 + EDGE) * s
	local high = (HIGH + 2 * EDGE) * s
	local middle = root.AbsolutePosition.X + root.AbsoluteSize.X / 2
	local shift, y, inBar = 0, spot.below, false
	local bar = spot.bar
	if bar and high <= bar and spot.right - spot.left >= 2 * half then
		-- the middle of the screen, moved only as far as the buttons at either side ask
		shift = math.clamp(middle, spot.left + half, spot.right - half) - middle
		y = -bar + (bar - HIGH * s) / 2
		inBar = true
	end
	if p.scale.Scale ~= s then
		p.scale.Scale = s
	end
	local at = UDim2.new(0.5, math.floor(shift + 0.5), 0, math.floor(y + 0.5))
	if p.holder.Position ~= at then
		p.holder.Position = at
	end
	p.holder.Visible = true
	return inBar
end

return DayStart
