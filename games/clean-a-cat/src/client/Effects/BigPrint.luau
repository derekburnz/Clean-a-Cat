--!strict
-- BigPrint (switch bigPrint, issue 3229, the last item of the wash loop polish): the photo's print, big enough for
-- a child to see on a phone. The final wash check (docs/playtests/2026-12-16-wash-loop-final.md) measured washFinal's
-- upright card at about 15 x 20 px on a 749 px wide screen: it is a 0.6 stud card beside a cat. With the switch on a
-- copy of the photo pops out of the camera's top onto the screen: an instant photo with the clean cat's portrait in
-- it, its picture SHARE of the screen's height (66 px on an iPhone 14, 57 px on a Galaxy A06), tilted a little. It
-- pops up beside the camera in POP seconds, develops from dark in DEVELOP, stays while the print ticks, and when the
-- print ends (as the recap card draws) flies into the card's portrait in FLY seconds, shrinking and fading. So the
-- card still comes about 1.06 s after the snap: nothing here waits, and nothing takes a tap (no piece is Active).
--
-- It keeps clear of Roblox's touch controls at every size: its middle stays KEEP px from each side, past the
-- thumbstick's and the jump button's zones (200 px each, the UI gate's), and under Roblox's top bar.
-- Comfort: with Reduced Motion or Less sparkle it does not pop, tilt or fly: it shows at its place, then fades.
-- Effects only: PhotoFx draws it into its own screen layer (CleanACat_Fx_PhotoFlash, which camera mode keeps) and
-- steps it from its beat; the cat is the one EffectsController noted at the last clean, fluff or bow moment.
--
--   BigPrint.side(viewHeight) -> number            pure: the picture's side, px
--   BigPrint.card(side) -> (wide, tall, edge)      pure: the photo's size and its white edge, px
--   BigPrint.rest(viewWide, viewHigh, fromX, fromY, wide, tall, top) -> (x, y)
--                                                  pure: the middle of the photo at rest
--   BigPrint.at(t, out, still?) -> Show            pure: the photo t seconds after the print began (`out`: seconds the
--                                                  print ticks)
--   BigPrint.seconds(out, gone?) -> number         pure: seconds until it is gone
--
-- Switch printGone (issue 3500; Derek 2026-12-17: the print "shows over nice wash! menu for wash recap for a little
-- bit which is not good should dissapear"): the flight into the card drew over the recap for FLY seconds. With
-- `gone` (PhotoFx reads the switch at each tap) the photo shrinks a little and fades at its place from LEAVE before
-- the print's end and is gone GONE_BY before it, so it has left before the recap card draws (at the print's end with
-- washFinal). If a recap card or strip shows sooner (an older card timing) it hides that frame. No timing changes.
-- Switch photoMove (issue 5192): with printGone too, the photo grows from ALIVE_FROM to full size and sways from TILT to
-- ALIVE_TILT for as long as it is up, so it never stands still. Never past full size; not with Reduced Motion.
--   BigPrint.alive(t, out) -> (scale, tilt)        pure: that motion t seconds in
--   BigPrint.kindOf(name, mascot, attribute) -> string   pure: which cat a wash model is ("" when unknown)
--   BigPrint.wornBy(cat) -> string?                (bowInPictures, issue 4165) the bow that cat wears, for the photo
--   BigPrint.note(cat)                             the cat in the tub now (EffectsController)
--   BigPrint.show(layer, from, still, gone?, move?) -> Handle    draws it; handle.step(t, out) each frame
local BigPrint = {}

BigPrint.FLAG = "bigPrint"
BigPrint.SHARE = 0.17 -- the picture's side, of the screen's height
BigPrint.MIN = 56 -- px: a portrait is drawn at 48 px or larger (UI/Portraits), with room
BigPrint.MAX = 170
BigPrint.EDGE = 0.09 -- the white edge at the top and sides, of the picture's side
BigPrint.LIP = 0.26 -- the wider white edge under the picture
BigPrint.KEEP = 208 -- px from each side to the photo's edge: past the touch controls' zones
BigPrint.TOP_GAP = 8 -- px under Roblox's top bar
BigPrint.POP = 0.18 -- seconds from the camera to its place
BigPrint.DEVELOP = 0.3 -- seconds from dark to the picture
BigPrint.FLY = 0.25 -- seconds into the recap card, from the print's end
BigPrint.START = 0.3 -- its scale as it leaves the camera
BigPrint.OVER = 1.7 -- the pop's overshoot (a back ease: about 10% past full size)
BigPrint.END = 0.5 -- its scale as it lands
BigPrint.FADE_FROM = 0.4 -- share of the flight after which it fades
BigPrint.TILT = -5 -- degrees at rest
BigPrint.STILL_FADE = 0.1 -- seconds: the fade in with Reduced Motion
BigPrint.LOOK = 0.08 -- seconds between looks for the recap card's portrait while it flies
BigPrint.GONE_FLAG = "printGone"
BigPrint.LEAVE = 0.22 -- (printGone) seconds before the print's end that it starts to leave
BigPrint.GONE_BY = 0.04 -- (printGone) seconds before the print's end that it is all gone: a frame or two of room
BigPrint.GONE_SCALE = 0.85 -- (printGone) its scale as it fades out

BigPrint.ALIVE_FROM = 0.9 -- (photoMove) its scale once it has popped; it grows to full size as it leaves
BigPrint.ALIVE_TILT = 3 -- (photoMove) degrees it has swayed to by then, from TILT

export type Show = {
	scale: number, -- of full size
	move: number, -- 0 at the camera, 1 at its place
	fly: number, -- 0 at its place, 1 on the recap card
	fade: number, -- 0 solid, 1 gone
	develop: number, -- 0 dark, 1 the picture
}

export type Handle = {
	step: (t: number, out: number) -> (),
	destroy: () -> (),
}

local function finite(value: number): boolean
	return value == value and value > -math.huge and value < math.huge
end

function BigPrint.side(viewHeight: number): number
	if not finite(viewHeight) or viewHeight <= 0 then
		return BigPrint.MIN
	end
	return math.clamp(math.floor(viewHeight * BigPrint.SHARE + 0.5), BigPrint.MIN, BigPrint.MAX)
end

function BigPrint.card(side: number): (number, number, number)
	local edge = math.max(4, math.floor(side * BigPrint.EDGE + 0.5))
	local lip = math.max(edge, math.floor(side * BigPrint.LIP + 0.5))
	return side + edge * 2, side + edge + lip, edge
end

-- The photo's middle at rest: halfway from the camera's place on the screen to the screen's middle and above the
-- camera, kept KEEP from each side (clear of the thumbstick and the jump button whatever its height), under the top
-- bar and in the upper half. A camera that is not on the screen counts as left of the middle, a little under it.
function BigPrint.rest(
	viewWide: number,
	viewHigh: number,
	fromX: number,
	fromY: number,
	wide: number,
	tall: number,
	top: number
): (number, number)
	if not finite(fromX) or fromX < 0 or fromX > viewWide then
		fromX = viewWide * 0.3
	end
	if not finite(fromY) or fromY < 0 or fromY > viewHigh then
		fromY = viewHigh * 0.55
	end
	local low = BigPrint.KEEP + wide / 2
	local high = viewWide - BigPrint.KEEP - wide / 2
	local x = if high >= low
		then math.clamp((fromX + viewWide / 2) / 2, low, high)
		else viewWide / 2
	local ceiling = top + BigPrint.TOP_GAP + tall / 2
	local floor = math.max(ceiling, viewHigh / 2)
	return x, math.clamp(fromY - tall, ceiling, floor)
end

function BigPrint.seconds(out: number, gone: boolean?): number
	if gone then
		return math.max(0, out - BigPrint.GONE_BY)
	end
	return out + BigPrint.FLY
end

-- (printGone) The photo leaving before the print's end: it stays at its place, shrinks a little and fades.
local function leaving(t: number, out: number, still: boolean?): Show
	local start = out - BigPrint.LEAVE
	local f = math.clamp((t - start) / (BigPrint.LEAVE - BigPrint.GONE_BY), 0, 1)
	if t >= out - BigPrint.GONE_BY then
		f = 1
	end
	if still then
		local shown = math.clamp(t / BigPrint.STILL_FADE, 0, 1)
		return { scale = 1, move = 1, fly = 0, fade = math.max(1 - shown, f), develop = 1 }
	end
	local u = math.clamp(t / BigPrint.POP, 0, 1)
	local back = u - 1
	local pop = 1 + back * back * ((BigPrint.OVER + 1) * back + BigPrint.OVER)
	local scale = BigPrint.START + (1 - BigPrint.START) * pop
	return {
		scale = scale * (1 - (1 - BigPrint.GONE_SCALE) * f),
		move = 1 - (1 - u) * (1 - u),
		fly = 0,
		fade = f,
		develop = math.clamp(t / BigPrint.DEVELOP, 0, 1),
	}
end

function BigPrint.alive(t: number, out: number): (number, number)
	local u = if out > 0 then math.clamp(t / out, 0, 1) else 1
	return BigPrint.ALIVE_FROM + (1 - BigPrint.ALIVE_FROM) * u,
		BigPrint.TILT + (BigPrint.ALIVE_TILT - BigPrint.TILT) * u
end

function BigPrint.at(t: number, out: number, still: boolean?, gone: boolean?): Show
	if gone then
		return leaving(t, out, still)
	end
	local f = math.clamp((t - out) / BigPrint.FLY, 0, 1)
	local fade = math.clamp((f - BigPrint.FADE_FROM) / (1 - BigPrint.FADE_FROM), 0, 1)
	if still then
		-- no pop and no flight: it fades in at its place and out again
		local shown = math.clamp(t / BigPrint.STILL_FADE, 0, 1)
		return { scale = 1, move = 1, fly = 0, fade = math.max(1 - shown, f), develop = 1 }
	end
	local u = math.clamp(t / BigPrint.POP, 0, 1)
	local back = u - 1
	local pop = 1 + back * back * ((BigPrint.OVER + 1) * back + BigPrint.OVER) -- a back ease out
	local scale = BigPrint.START + (1 - BigPrint.START) * pop
	return {
		scale = scale * (1 - (1 - BigPrint.END) * f * f),
		move = 1 - (1 - u) * (1 - u),
		fly = f * f,
		fade = fade,
		develop = math.clamp(t / BigPrint.DEVELOP, 0, 1),
	}
end

-- Which cat a wash model is: the kitten when ScrubController marked it so, else the model's own "Cat" note, else
-- the kind in its asset name (CleanACat_Cat_<Kind>_Dirty_Sit). "" when none: the portrait's stand-in draws.
function BigPrint.kindOf(name: string, mascot: boolean, attribute: any): string
	if mascot then
		return "Suds"
	end
	if type(attribute) == "string" and attribute ~= "" then
		return attribute
	end
	return string.match(name, "^CleanACat_Cat_([%w]+)_") or ""
end

-- (bowInPictures) The bow id on the bow model `cat` wears ("BowMintDouble", Spa/BowFit's WornBow), nil when none.
function BigPrint.wornBy(cat: Instance?): string?
	if cat == nil or not cat:IsDescendantOf(game) then
		return nil
	end
	local BowWornRules = require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("BowWornRules")
	) :: any
	return BowWornRules.worn(cat)
end

local noted: Model? = nil

-- (bowInPictures) Fetches the picture of the bow `cat` wears, so it is there when his photo and result card draw a
-- few seconds later and never pops in after them. Only that one picture, only once a bow is on; nothing at join.
local function warmBow(cat: Model)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any
	local BowWornRules = require(Shared:WaitForChild("BowWornRules")) :: any
	if not LiveFlags.isOn(BowWornRules.FLAG) then
		return
	end
	local worn = BigPrint.wornBy(cat)
	if worn == nil then
		return
	end
	local kind =
		BigPrint.kindOf(cat.Name, cat:GetAttribute("Mascot") == true, cat:GetAttribute("Cat"))
	local key = BowWornRules.key(kind, worn)
	if key == nil then
		return
	end
	local UI = (script :: any).Parent.Parent:WaitForChild("UI") :: Instance
	local Portraits = require(UI:WaitForChild("Portraits")) :: any
	local image = Portraits.IMAGES[BowWornRules.image(key)]
	if type(image) == "string" and image ~= "" then
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync({ image })
		end)
	end
end

function BigPrint.note(cat: Model)
	noted = cat
	task.spawn(warmBow, cat)
end

-- Whether `piece` and everything over it up to `stop` is shown.
local function seen(piece: Instance, stop: Instance): boolean
	local up: Instance? = piece
	while up ~= nil and up ~= stop do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		if up:IsA("ScreenGui") and not up.Enabled then
			return false
		end
		up = up.Parent
	end
	return true
end

-- The middle of the recap's portrait (the full card's, else the strip's) in `root`'s own pixels, when it shows now.
-- UI/Recap names them: Recap, then CardHolder or StripHolder, then TileBox.
local function cardSpot(root: GuiObject): Vector2?
	local playerGui = root:FindFirstAncestorOfClass("PlayerGui")
	local recap = if playerGui then playerGui:FindFirstChild("Recap", true) else nil
	if playerGui == nil or recap == nil then
		return nil
	end
	for _, name in { "CardHolder", "StripHolder" } do
		local holder = recap:FindFirstChild(name)
		local tile = if holder then holder:FindFirstChild("TileBox", true) else nil
		if tile and tile:IsA("GuiObject") and tile.AbsoluteSize.X > 1 and seen(tile, playerGui) then
			return tile.AbsolutePosition + tile.AbsoluteSize / 2 - root.AbsolutePosition
		end
	end
	return nil
end

-- Draws the photo into `layer` (a ScreenGui over the whole screen). `from`: the camera's top in the layer's pixels.
-- `gone` (printGone): it leaves before the print's end and never draws while a recap shows. `move` (photoMove): see
-- BigPrint.alive.
function BigPrint.show(
	layer: ScreenGui,
	from: Vector2,
	still: boolean,
	gone: boolean?,
	move: boolean?
): Handle
	local UI = (script :: any).Parent.Parent:WaitForChild("UI") :: Instance
	local Kit = require(UI:WaitForChild("Kit")) :: any
	local Portraits = require(UI:WaitForChild("Portraits")) :: any
	local CatRules = require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CatRules")
	) :: any
	local PhotoFx = require(script.Parent:WaitForChild("PhotoFx")) :: any

	local root = Instance.new("Frame")
	root.Name = "BigPrint"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Size = UDim2.fromScale(1, 1)
	root.Active = false
	root.Parent = layer

	local view = layer.AbsoluteSize
	local side = BigPrint.side(view.Y)
	local wide, tall, edge = BigPrint.card(side)
	local top = game:GetService("GuiService"):GetGuiInset().Y
	local restX, restY = BigPrint.rest(view.X, view.Y, from.X, from.Y, wide, tall, top)
	local rest = Vector2.new(restX, restY)
	if not finite(from.X) or not finite(from.Y) then
		from = rest
	end

	local card = Instance.new("CanvasGroup")
	card.Name = "Photo"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Size = UDim2.fromOffset(wide, tall)
	card.BackgroundColor3 = PhotoFx.WHITE
	card.BorderSizePixel = 0
	card.GroupTransparency = 1
	card.Active = false
	Kit.corner(card, UDim.new(0, math.max(3, math.floor(edge * 0.6))))
	local outline = Kit.stroke(card, 3)
	card.Parent = root
	local grow = Instance.new("UIScale")
	grow.Scale = BigPrint.START
	grow.Parent = card

	local picture = Instance.new("Frame")
	picture.Name = "Picture"
	picture.BackgroundTransparency = 1
	picture.BorderSizePixel = 0
	picture.Position = UDim2.fromOffset(edge, edge)
	picture.Size = UDim2.fromOffset(side, side)
	picture.Parent = card
	local cat = noted
	local kind = ""
	if cat ~= nil and cat:IsDescendantOf(game) then
		kind =
			BigPrint.kindOf(cat.Name, cat:GetAttribute("Mascot") == true, cat:GetAttribute("Cat"))
	end
	local tile = Portraits.draw(kind, CatRules.rarityOf(kind) or "Common", picture)
	-- (bowInPictures, issue 4165) the photo shows the bow he wears: Spa/BowFit's model in his head names it
	Portraits.wear(tile, kind, BigPrint.wornBy(cat))

	-- the undeveloped photo: a dark sheet over the picture that clears
	local dark = Instance.new("Frame")
	dark.Name = "Undeveloped"
	dark.BackgroundColor3 = PhotoFx.DARK
	dark.BorderSizePixel = 0
	dark.Position = picture.Position
	dark.Size = picture.Size
	dark.ZIndex = 5
	Kit.corner(dark, UDim.new(0.14, 0))
	dark.Parent = card

	local target: Vector2? = nil
	local looked = -math.huge
	local handle = {}
	function handle.step(t: number, out: number)
		if root.Parent == nil then
			return
		end
		if gone then
			-- (printGone) a recap that shows sooner than the print's end: hide at once, never over it
			if root.Visible and t - looked >= BigPrint.LOOK then
				looked = t
				if cardSpot(root) ~= nil then
					root.Visible = false
				end
			end
			if not root.Visible then
				return
			end
		end
		local show = BigPrint.at(t, out, still, gone)
		if not gone and show.fly > 0 and target == nil and t - looked >= BigPrint.LOOK then
			looked = t
			target = cardSpot(root)
		end
		-- no card to fly to (a strip recap, a slow answer): it drifts to the screen's middle as it fades
		local land = target or Vector2.new(view.X / 2, view.Y / 2)
		local at = from:Lerp(rest, show.move):Lerp(land, show.fly)
		card.Position = UDim2.fromOffset(at.X, at.Y)
		local size, tilt = 1, BigPrint.TILT
		if move and gone and not still then
			size, tilt = BigPrint.alive(t, out)
		end
		card.Rotation = if still then 0 else tilt * show.move * (1 - show.fly)
		grow.Scale = show.scale * size
		card.GroupTransparency = show.fade
		outline.Transparency = show.fade
		dark.BackgroundTransparency = show.develop
	end
	function handle.destroy()
		root:Destroy()
	end
	return handle
end

return BigPrint
