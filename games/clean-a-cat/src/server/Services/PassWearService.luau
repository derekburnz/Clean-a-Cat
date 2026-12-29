--!strict
-- PassWearService: the CatPass outfit and spa theme a player has on (PassWearRules, issue 1883, claim issue 1979).
-- The save keeps the pick (save.catPass.wear). The client asks for one thing (REMOTE: a kind and an item, or NONE to
-- take the kind off), and the server puts on only an item the save owns. What is on is shown two ways:
--   * the outfit as the Player attribute OUTFIT_ATTRIBUTE, which every client reads to dress that player's pets
--     (client Spa/PetOutfit, PetController);
--   * the theme as Model-Agent's model in the player's plot at THEME_SPOT, one model out and one in.
-- CatPassService calls `given` when a claim gives an outfit or a theme, so a first one goes on by itself.
-- What is on is the save's, not a season's: it is read from the save even between seasons.
-- Behind the LiveFlags switch passWear, and it needs catPass.
-- (christmasEvent, issue 2149) The Winter Bells outfits and spa looks the save owns (bellsItems) can be worn too, while
-- christmasEvent is on: the rules see them through PassWearRules.withOwned. BellService calls `gotten` after a buy or a
-- present, so a first one goes on by itself as a claim's does.
-- (adventStar, issue 2225) The advent star (AdventRules.STAR), kept once door 24 is in the save's adventOpened, can be
-- worn as a theme while adventStar is on, also after the event: the rules see it through PassWearRules.withKept.
-- (wallLooks, issue 2578) A built wall look (PassWearRules.BUILT: the Bubble Wallpaper once built) can be worn as a
-- theme while wallLooks is on: the rules see it through PassWearRules.withBuilt. It is not put on by itself (plain
-- walls by default), and its model is the build's own, the walk-in room's where it has one (CatalogueRules.modelFor).
-- (looksPacks, issue 2361) The looks of a bought pack (save.packs) can be worn too, whatever the switch (it only opens
-- the sale): the rules see them through PassWearRules.withPacks. LooksPackService calls `gotten` after a pack's grant.
-- (insideLooks, issue 2816) The worn look also reads inside the room (Util/SpaInside, ThemeInsideRules).
-- (patternLooks, issue 2997) The pattern looks bought with coins (PatternLookRules, the save's catPass.wear) can be
-- worn while patternLooks is on: the rules see them through PassWearRules.withPatterns. They have no model: an empty
-- theme model stands, and the pattern is built on the walls (Util/SpaInside, WallPatternRules). PatternLookService
-- calls `bought` after a buy, which puts the look on. The worn look's sign skin goes on the Player attribute
-- PatternLookRules.SIGN_ATTRIBUTE, which every client draws on that spa's name signs.
-- (wearSlots, issue 3768) With that switch on, each slot of PassWearRules.SLOT_KEYS keeps its own pick: one theme
-- model stands per theme slot (walls, counter, lights, roof, holiday), each dressed on its own, so a wallpaper no
-- longer takes the counter look off; and the pets' neck slot goes on the Player attribute PassWearRules.NECK_ATTRIBUTE
-- beside the head outfit. A take-off names its slot (PassWearRules.offAsk).
-- (roofSplit, issue 3924) What a look hangs from the ceiling is a look of its own in the roof slot (RoofLookRules): a
-- look's own model stands without its ceiling pieces, and its roof look stands only those, or hangs the overhead model.
-- (collectionBonus, issue 2191) It also keeps the Player attribute CollectionRules.COUNT_ATTRIBUTE: how many cosmetics
-- count toward the collection bonus (PetService.perks adds the luck), sent again on join, a claim and a bells item.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdventRules = require(Shared:WaitForChild("AdventRules"))
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local CatalogueRules = require(Shared:WaitForChild("CatalogueRules"))
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local CollectionRules = require(Shared:WaitForChild("CollectionRules"))
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local CounterLookRules = require(Shared:WaitForChild("CounterLookRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local LooksPackRules = require(Shared:WaitForChild("LooksPackRules"))
local PassWearRules = require(Shared:WaitForChild("PassWearRules"))
local PatternLookRules = require(Shared:WaitForChild("PatternLookRules"))
local RoofLookRules = require(Shared:WaitForChild("RoofLookRules"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local Signal = require(Shared:WaitForChild("Signal"))
local SolidWallRules = require(Shared:WaitForChild("SolidWallRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local ThemeInsideRules = require(Shared:WaitForChild("ThemeInsideRules"))
local ThemeOutsideRules = require(Shared:WaitForChild("ThemeOutsideRules"))
local WaitWindowRules = require(Shared:WaitForChild("WaitWindowRules"))
local WallPatternRules = require(Shared:WaitForChild("WallPatternRules"))

local AssetStashService = require(script.Parent:WaitForChild("AssetStashService"))
local CounterGrowService = require(script.Parent:WaitForChild("CounterGrowService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local StationService = require(script.Parent:WaitForChild("StationService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local CounterLook = require(script.Parent.Parent.Util.CounterLook)
local SpaInside = require(script.Parent.Parent.Util.SpaInside)
local SpaOutside = require(script.Parent.Parent.Util.SpaOutside)
local SpaPlain = require(script.Parent.Parent.Util.SpaPlain)

local PassWearService = {}

-- (cosmeticCrates) a look went into a player's save (gotten): CosmeticCrateService shows the chances left
PassWearService.got = Signal.new() :: Signal.Signal<Player>

local FLOOR_FLAG = "themeFloor"

-- the theme models standing in each player's plot, by Pass.wear slot key (wearSlots: one per theme slot; with the
-- switch off only the kind's own key, "theme")
local themes: { [Player]: { [string]: Model } } = {}

local function on(): boolean
	return LiveFlags.isOn(PassWearRules.FLAG) and LiveFlags.isOn(CatPassRules.FLAG)
end

-- (wearSlots) one look per slot
local function slotsOn(): boolean
	return LiveFlags.isOn(PassWearRules.SLOT_FLAG)
end

-- (roofSplit) roofs are looks of their own; they need the roof slot (wearSlots)
local function splitOn(): boolean
	return slotsOn() and LiveFlags.isOn(RoofLookRules.FLAG)
end

-- (roofSplit) whether the looks with an overhead model of their own hang it in this place (SpaInside.dress)
local function overheadsOn(): boolean
	return LiveFlags.isOn(ThemeInsideRules.FLAG)
		and LiveFlags.isOn(ThemeInsideRules.OVERHEAD_FLAG)
		and SpaLayout.inside()
end

-- (roofSplit) Takes out of `theme`, a copy of a look's own model, what the other half shows: the ceiling pieces for the
-- look itself, everything else for its roof look; and with `star` (the advent star is on) the roof's middle piece.
local function keepHalf(theme: Model, isRoof: boolean, star: boolean)
	local pivot = theme:GetPivot()
	for _, part in theme:GetDescendants() do
		if part:IsA("BasePart") then
			local base = part :: BasePart
			local at = pivot:PointToObjectSpace(base.Position)
			local ceiling = RoofLookRules.isCeiling(at)
			if ceiling ~= isRoof or (isRoof and star and RoofLookRules.isCentre(at, base.Size)) then
				base:Destroy()
			end
		end
	end
end

-- (collectionBonus) The count of cosmetics that count, with `pass` when the caller holds a newer one than the save.
local function showCollection(player: Player, pass: CatPassRules.Pass?)
	local save = DataService.get(player)
	if save == nil or not LiveFlags.isOn(CollectionRules.FLAG) then
		player:SetAttribute(CollectionRules.COUNT_ATTRIBUTE, nil)
		return
	end
	local data = save :: any
	player:SetAttribute(
		CollectionRules.COUNT_ATTRIBUTE,
		CollectionRules.count(data.bellsItems, pass or data.catPass, data.bellsSource)
	)
end

-- Takes out the theme standing in slot `slot` of the player's plot, or (nil) every slot's.
local function clearTheme(player: Player, slot: string?)
	local standingBy = themes[player]
	if standingBy == nil then
		return
	end
	for key, standing in table.clone(standingBy) do
		if slot == nil or key == slot then
			standingBy[key] = nil
			SpaOutside.undress(standing) -- (outsideLooks) the plot's trim and bands get their own colours back
			SpaInside.undress(standing) -- (insideLooks, issue 2824) and the inside bands, pilasters and posts
			CounterLook.undress(standing) -- (counterLooks, issue 3769) and the counter
			standing:Destroy()
		end
	end
	if next(standingBy) == nil then
		themes[player] = nil
	end
end

-- (switch solidWalls, issue 2833) Paints the player's plot's walls one colour, or gives the plot its own colours
-- back. A worn look comes off first when that changes, so it never keeps (and later gives back) the wrong colours;
-- drawTheme then stands it again over the new walls.
local function solidPlot(player: Player, plot: Model)
	local solid = LiveFlags.isOn(SolidWallRules.FLAG)
	if SpaPlain.isOn(plot) ~= solid then
		clearTheme(player)
		if solid then
			SpaPlain.paint(plot)
		else
			SpaPlain.clear(plot)
		end
	elseif solid then
		SpaPlain.paint(plot) -- a tier's pieces back in the plot
	end
end

-- (solidWalls) The same for every plot no player has: their looks never stand, so they only need the walls.
local function solidFree()
	local owned: { [Model]: boolean } = {}
	for _, player in Players:GetPlayers() do
		local slot = SpaLayout.slotOf(player)
		local plot = if slot then SpaLayout.plotModel(slot) else nil
		if plot then
			owned[plot] = true
		end
	end
	local solid = LiveFlags.isOn(SolidWallRules.FLAG)
	for slot = 1, SpaLayout.PLOT_COUNT do
		local plot = SpaLayout.plotModel(slot)
		if plot and not owned[plot] then
			if solid then
				SpaPlain.paint(plot)
			else
				SpaPlain.clear(plot)
			end
		end
	end
end

-- Stands `item`'s theme in slot `wearSlot` (a Pass.wear key) of the player's plot, or takes that slot's theme out
-- for nil. The plot's walls were made ready first (solidPlot, in drawThemes). `star`: the advent star is on.
local function drawTheme(player: Player, wearSlot: string, item: string?, star: boolean)
	local slot = SpaLayout.slotOf(player)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	local name: string? = if item then PassWearRules.asset(PassWearRules.THEME, item) else nil
	if slot == nil or plot == nil or name == nil then
		clearTheme(player, wearSlot)
		return
	end
	-- (wallLooks) a built look's model is the build's: the walk-in room has its own
	local model = CatalogueRules.modelFor(name :: string, SpaLayout.inside())
	local standing = if themes[player] then themes[player][wearSlot] else nil
	local outside = LiveFlags.isOn(ThemeOutsideRules.FLAG)
	local inside = LiveFlags.isOn(ThemeInsideRules.FLAG)
	local roof = outside and LiveFlags.isOn(ThemeOutsideRules.ROOF_FLAG) -- (roofLooks, issue 2998)
	-- (roofSplit) which half of the look this model shows: nil with the switch off, or for a look with no roof look
	local split = splitOn()
	local roofLook = if split then RoofLookRules.get(item) else nil
	local ownRoof = roofLook or (if split then RoofLookRules.of(item) else nil)
	local half: string? = nil
	if ownRoof and ownRoof.own then
		half = if roofLook == nil then "look" elseif star then "roofStar" else "roof"
	end
	-- (treeAside, issue 3900) the Lit tree stands by the front window, out of the aisle
	local aside = PassWearRules.aside(
		item :: string,
		WaitWindowRules.on(SpaLayout.inside(), LiveFlags.isOn),
		LiveFlags.isOn
	)
	if
		standing
		and standing.Parent == plot
		and standing:GetAttribute("PassThemeId") == item
		and standing:GetAttribute("PassThemeModel") == model
		and standing:GetAttribute("PassThemeOutside") == outside
		and standing:GetAttribute("PassThemeInside") == inside
		and standing:GetAttribute("PassThemeRoof") == roof
		and standing:GetAttribute("PassThemeHalf") == half
		and standing:GetAttribute("PassThemeAside") == aside
	then
		-- the same theme already stands in this plot; (insideLooks) step round a new build or shelf if one came,
		-- (issue 2824) and paint a tier's pieces that came back into the plot
		if outside then
			SpaOutside.dress(plot, standing, item, inside, roof)
		end
		if inside then
			SpaInside.dress(plot, standing, item, split)
		end
		CounterLook.dress(plot, standing, item) -- (counterLooks, issue 3769) a new build or place takes it too
		return
	end
	clearTheme(player, wearSlot)
	-- in Assets, or (catStash) a Build piece still kept in ServerStorage
	local asset: Instance? = AssetStashService.find(model)
	if roofLook and not roofLook.own then
		asset = Instance.new("Model") -- (roofSplit) an empty one holds its overhead model (SpaInside)
	end
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	-- (switch counterWall, issue 2579) a theme made for the plot's own counter has a twin for the wall counter,
	-- named <name>Wall (the gingerbread fronts); every other theme has none and stands as it is
	local wallTwin = if assets
			and roofLook == nil
			and SpaLayout.counterWall()
		then AssetStashService.find((name :: string) .. "Wall")
		else nil
	if wallTwin and wallTwin:IsA("Model") then
		asset = wallTwin
	end
	if
		(asset == nil or not asset:IsA("Model"))
		and PassWearRules.isPattern(PassWearRules.THEME, item :: string)
	then
		-- (patternLooks) a pattern look has no model of its own: an empty one holds its wall pieces
		asset = Instance.new("Model")
	end
	if asset == nil or not asset:IsA("Model") then
		return -- a build with no such model: nothing is drawn, and the pick stays saved
	end
	local spot = plot:FindFirstChild(PassWearRules.THEME_SPOT, true)
	local at: CFrame
	if spot ~= nil and spot:IsA("Attachment") then
		at = (spot :: Attachment).WorldCFrame
	elseif SpaLayout.plotSpot(PassWearRules.THEME_SPOT) ~= nil then
		at = SpaLayout.slotSpot(PassWearRules.THEME_SPOT, slot)
	else
		return
	end
	-- (switch themeFloor, issue 2613) a theme is built in the plot's frame, from the plot's pivot; the spot is on the
	-- floor, FloorHeight over that pivot, so the theme stood that much too high. (wallLooks) A built look is the
	-- build's model, made to stand on the spot as CatalogueService places it, so it is not lowered.
	local floor = plot:GetAttribute("FloorHeight")
	if
		LiveFlags.isOn(FLOOR_FLAG)
		and type(floor) == "number"
		and not PassWearRules.isBuilt(PassWearRules.THEME, item :: string)
	then
		at *= CFrame.new(0, -floor, 0)
	end
	if aside then
		at *= CFrame.new(aside)
	end
	local clone = (asset :: Model):Clone() :: Model
	clone.Name = PassWearRules.THEME_MODEL
	clone:SetAttribute("PassThemeId", item)
	clone:SetAttribute("PassThemeModel", model)
	clone:SetAttribute("PassThemeOutside", outside)
	clone:SetAttribute("PassThemeInside", inside)
	clone:SetAttribute("PassThemeRoof", roof)
	clone:SetAttribute("PassThemeHalf", half)
	clone:SetAttribute("PassThemeAside", aside)
	for _, part in clone:GetDescendants() do
		if part:IsA("BasePart") then
			local base = part :: BasePart
			base.Anchored = true
			base.CanCollide = false
			base.CanTouch = false
			base.CanQuery = false
		end
	end
	clone:SetAttribute("PassThemeSlot", wearSlot) -- (wearSlots) which slot it stands for
	clone:PivotTo(at)
	if half then
		keepHalf(clone, roofLook ~= nil, star)
	end
	clone.Parent = plot
	local standingBy = themes[player] or {}
	themes[player] = standingBy
	standingBy[wearSlot] = clone
	-- (switch outsideLooks, issue 2798) a wall look dresses the spa's outside too: skins in the theme, trim recoloured
	if outside then
		SpaOutside.dress(plot, clone, item, inside, roof)
	end
	-- (switch insideLooks, issue 2816) and reads inside too: inside wall colour, wreaths, lights or snow
	if inside then
		SpaInside.dress(plot, clone, item, split)
	end
	-- (counterLooks, issue 3769) a counter look dresses the whole counter, not only its fronts
	CounterLook.dress(plot, clone, item)
	if wallTwin then
		CounterGrowService.refresh(player) -- its fronts of places not bought yet go away with those places
	end
end

-- Stands every theme slot's pick (`worn`, by Pass.wear key) in the player's plot, and takes out the slots with none.
-- The walls (the kind's own slot) go first: the other slots' pieces stand over them.
local function drawThemes(player: Player, worn: { [string]: string })
	local slot = SpaLayout.slotOf(player)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	if plot then
		solidPlot(player, plot)
	end
	local star = worn.themeHoliday == AdventRules.STAR
	for _, wearSlot in PassWearRules.SLOT_KEYS[PassWearRules.THEME] do
		drawTheme(player, wearSlot, worn[wearSlot], star)
	end
end

-- Shows what `pass` has on: the pets' outfit, the plot's theme and the window's state. Nothing with the switch off.
local function apply(player: Player, pass: CatPassRules.Pass?)
	local slots = slotsOn()
	local outfit: string? = nil
	local neck: string? = nil
	local themesOn: { [string]: string } = {}
	if pass and on() then
		outfit = PassWearRules.worn(pass, PassWearRules.OUTFIT, slots)
		-- (wearSlots) the neck slot beside the head; nil with the switch off (the outfit slot holds both then)
		neck = if slots
			then PassWearRules.wornIn(pass, PassWearRules.OUTFIT, "outfitNeck", true)
			else nil
		themesOn = PassWearRules.wornAll(pass, PassWearRules.THEME, slots)
	end
	local theme: string? = themesOn[PassWearRules.THEME]
	if player:GetAttribute(PassWearRules.OUTFIT_ATTRIBUTE) ~= outfit then
		player:SetAttribute(PassWearRules.OUTFIT_ATTRIBUTE, outfit)
	end
	if player:GetAttribute(PassWearRules.NECK_ATTRIBUTE) ~= neck then
		player:SetAttribute(PassWearRules.NECK_ATTRIBUTE, neck)
	end
	-- (petAccessories, issue 2995) the face and back accessories, each in its own attribute
	for _, kind in { PassWearRules.FACE, PassWearRules.BACK } do
		local id: string? = if pass and on() then PassWearRules.worn(pass, kind) else nil
		local attribute = PassWearRules.ATTRIBUTES[kind]
		if player:GetAttribute(attribute) ~= id then
			player:SetAttribute(attribute, id)
		end
	end
	drawThemes(player, themesOn)
	-- (patternLooks) the worn look's sign skin, for every client to draw on this spa's name signs
	local sign: string? = nil
	local patternSkin = LiveFlags.isOn(PatternLookRules.FLAG)
		and PatternLookRules.sign(theme) ~= nil
	-- (frontLooks, issue 3033) the solid wall looks' skins
	local solidSkin = LiveFlags.isOn(PatternLookRules.FRONT_FLAG)
		and PatternLookRules.sign(theme) == nil
		and PatternLookRules.anySign(theme, true) ~= nil
	if patternSkin or solidSkin then
		sign = theme
	end
	if player:GetAttribute(PatternLookRules.SIGN_ATTRIBUTE) ~= sign then
		player:SetAttribute(PatternLookRules.SIGN_ATTRIBUTE, sign)
	end
	-- (issue 2258) the Winter Bells items from Robux, so the Looks window shows no luck chip on them
	local save = DataService.get(player)
	local data: any = save or {}
	NetService.fire(
		player,
		PassWearRules.STATE_REMOTE,
		if pass and on()
			then PassWearRules.state(
				pass,
				PassWearRules.paidOf(data.bellsItems, data.bellsSource),
				slots
			)
			else nil
	)
end

-- The save's pass as it stands, read and not written (CatPassService keeps the record itself).
local function passOf(save: SaveSchema.Save): CatPassRules.Pass
	return CatPassRules.clean((save :: any).catPass)
end

-- Writes what `pass` (from passOf) has on into the save. The save keeps its own record: CatPassService may be in the
-- middle of a claim on it, and a new table in its place lost what that claim wrote next (issue 4744: a paid level's
-- winter look went on by itself, and the season's own look given with it was gone).
local function keepWear(save: SaveSchema.Save, pass: CatPassRules.Pass)
	local data = save :: any
	if type(data.catPass) == "table" then
		data.catPass.wear = pass.wear
	else
		data.catPass = pass
	end
end

-- `pass` as the rules should see it: (christmasEvent) with the Winter Bells items the save owns, while the switch is
-- on. Its wear is `pass`'s own, so a pick on the view lands in `pass`.
-- (collectionBonus, issue 2191) With that switch on they stay wearable after the event too: an owned look is kept.
-- (adventStar, issue 2225) With that switch on, the advent star once door 24 is in the save.
-- (cosmeticCrates, issue 4743) With that switch on both show whatever the two others say, and a star from a crate too.
local function viewOf(save: SaveSchema.Save?, pass: CatPassRules.Pass): CatPassRules.Pass
	if save == nil then
		return pass
	end
	local view = pass
	local crates = CosmeticCrateRules.on()
	if LiveFlags.isOn(ChristmasRules.FLAG) or LiveFlags.isOn(CollectionRules.FLAG) or crates then
		view = PassWearRules.withOwned(view, ChristmasRules.cleanOwned((save :: any).bellsItems))
	end
	if crates then
		local data = save :: any
		if CosmeticCrateRules.ownsStar(data.bellsItems, data.adventOpened) then
			view = PassWearRules.withKept(view, { AdventRules.STAR })
		end
	elseif LiveFlags.isOn(PassWearRules.KEPT_FLAG) then
		view = PassWearRules.withKept(
			view,
			PassWearRules.kept(AdventRules.clean((save :: any).adventOpened))
		)
	end
	if LiveFlags.isOn(PassWearRules.BUILT_FLAG) then
		view = PassWearRules.withBuilt(view, PassWearRules.built(save.stations))
	end
	-- (patternLooks) the pattern looks bought with coins
	if LiveFlags.isOn(PatternLookRules.FLAG) then
		view = PassWearRules.withPatterns(view)
	end
	-- (looksPacks) a bought pack's looks, kept for good
	local packs = LooksPackRules.clean((save :: any).packs)
	if #packs > 0 then
		view = PassWearRules.withPacks(view, packs)
	end
	-- (roofSplit) last: each look owned above brings its roof look
	if splitOn() then
		view = PassWearRules.withRoofs(view, overheadsOn())
	end
	return view
end

local function refresh(player: Player)
	showCollection(player)
	local save = DataService.get(player)
	apply(player, if save then viewOf(save, passOf(save)) else nil)
end

local function refreshAll()
	for _, player in Players:GetPlayers() do
		refresh(player)
	end
end

-- (issue 4976) CatPassService put a lost look back into the save: the lists are sent again, and nothing goes on.
PassWearService.refresh = refresh

-- CatPassService gave `reward` into `pass` (the save's own record): an outfit or theme goes on by itself while
-- nothing of its kind is on, and the window's lists are sent again either way.
function PassWearService.given(player: Player, pass: CatPassRules.Pass, reward: CatPassRules.Reward)
	showCollection(player, pass)
	if not on() or table.find(PassWearRules.KINDS, reward.kind) == nil then
		return
	end
	local view = viewOf(DataService.get(player), pass)
	if PassWearRules.onGiven(view, reward, slotsOn()) then
		Telemetry.event(player, "pass_wear", 1, { reward.kind, reward.item or "", "claim" })
	end
	apply(player, view)
end

-- (christmasEvent) BellService gave Winter Bells item `id` (bought or a present), already in the save's bellsItems:
-- an outfit or look goes on by itself while nothing of its kind is on, and the window's lists are sent again.
-- (wallpaperOn, issue 3994) BuildService calls it for a built wall look whose build just finished (`source` "build").
function PassWearService.gotten(player: Player, kind: string, id: string, source: string?)
	showCollection(player)
	PassWearService.got:Fire(player)
	if not on() or table.find(PassWearRules.KINDS, kind) == nil then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local pass = passOf(save)
	local view = viewOf(save, pass)
	if PassWearRules.putOn(view, kind, id, slotsOn()) then
		keepWear(save, pass)
		Telemetry.event(player, "pass_wear", 1, { kind, id, source or "bells" })
	end
	apply(player, view)
end

-- (patternLooks) PatternLookService recorded pattern look `id` as bought in the save's catPass.wear: it goes on (the
-- player tapped it to have it), and the window's lists are sent again.
function PassWearService.bought(player: Player, id: string)
	PassWearService.got:Fire(player) -- (firstWalls) no first wallpaper crate any more
	if not on() then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local pass = passOf(save)
	local view = viewOf(save, pass)
	if PassWearRules.set(view, PassWearRules.THEME, id, slotsOn()) then
		keepWear(save, pass)
		Telemetry.event(player, "pass_wear", 1, { PassWearRules.THEME, id, "coins" })
	end
	apply(player, view)
end

local function onWear(player: Player, rawKind: unknown, rawItem: unknown, ...: unknown)
	if select("#", ...) > 0 or not on() then
		return
	end
	local kind = Guard.oneOf(rawKind, PassWearRules.KINDS)
	local item = Guard.id(rawItem)
	local save = DataService.get(player)
	if kind == nil or item == nil or save == nil then
		return
	end
	-- a take-off (NONE, or wearSlots' NONE with a slot) or an item of that kind the game has
	if PassWearRules.offSlot(kind, item, true) == nil and not PassWearRules.known(kind, item) then
		return
	end
	local pass = passOf(save)
	local view = viewOf(save, pass) -- (christmasEvent) Winter Bells items count as owned only through this view
	if not PassWearRules.set(view, kind, item, slotsOn()) then
		return -- not owned, or no change
	end
	keepWear(save, pass)
	Telemetry.event(player, "pass_wear", 1, { kind, item, "pick" })
	apply(player, view)
end

function PassWearService.Init(_services: { [string]: any }) end

function PassWearService.Start()
	NetService.on(PassWearRules.REMOTE, { perSecond = 2, burst = 4 }, onWear)
	DataService.onLoaded:Connect(function(player: Player)
		refresh(player)
	end)
	-- the plot drawn again (a build, the switches, the street): the theme stands where the plot is now
	StationService.onDrawn(function(player: Player, _folder: Folder)
		refresh(player)
		-- (issue 2824) once more after the other listeners: SpaShowService may put a tier's pieces back into the plot,
		-- and those take the look too
		task.defer(function()
			if player.Parent ~= nil then
				refresh(player)
			end
		end)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		clearTheme(player)
	end)
	-- (solidWalls) plots with no owner, and plots placed anew when the street changes
	SpaLayout.changed(function()
		task.defer(solidFree)
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SolidWallRules.FLAG)
		:Connect(function()
			refreshAll()
			solidFree()
		end)
	for _, flag in
		{
			PassWearRules.FLAG,
			CatPassRules.FLAG,
			ChristmasRules.FLAG,
			CollectionRules.FLAG,
			CosmeticCrateRules.FLAG,
			PassWearRules.KEPT_FLAG,
			PassWearRules.BUILT_FLAG,
			ThemeOutsideRules.FLAG,
			ThemeInsideRules.FLAG,
			PatternLookRules.FLAG,
			ThemeOutsideRules.ROOF_FLAG,
			ThemeInsideRules.CEILING_FLAG, -- (ceilingLooks, issue 3032)
			ThemeOutsideRules.FRONT_FLAG, -- (frontLooks, issue 3033)
			ThemeInsideRules.OVERHEAD_FLAG, -- (overheadLooks, issue 3073)
			WallPatternRules.BEHIND_FLAG, -- (paperBehind, issue 3745)
			CounterLookRules.FLAG, -- (counterLooks, issue 3769)
			PassWearRules.SLOT_FLAG, -- (wearSlots, issue 3768)
			RoofLookRules.FLAG, -- (roofSplit, issue 3924)
			PassWearRules.TREE_FLAG, -- (treeAside, issue 3900)
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refreshAll)
	end
	refreshAll()
	solidFree()
end

return PassWearService
