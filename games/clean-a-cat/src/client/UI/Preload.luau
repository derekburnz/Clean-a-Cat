--!strict
-- Preload (switch firstPreload, issue 1183): fetches the first session's pictures as the HUD starts, so a card never
-- draws a blank frame while its image comes down. Sync's smoke on e4bc0f9 saw the "Meet Suds!" portrait and its icons,
-- and the Starter ad's pack picture, blank for about 1 s the first time they showed. First the pictures the opening
-- shows (Suds, the starter pet, every HUD and card icon), then the cats' clean portraits for the first recaps. It
-- preloads ImageLabels, never the bare "rbxassetid://" strings (Icons.check says why).
--
-- A preload alone only downloads: Sync's check on e265ba4 still saw 0.2 to 0.3 s blank on each picture's first draw,
-- the time Roblox takes to turn a fetched image into one it can draw. So the pictures the opening shows (WARM) are
-- also drawn from the start, 1 px and all but see-through in a corner of a HUD layer under everything, which keeps
-- them ready to draw. They go after WARM_SECONDS, by when the opening's cards have shown.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CatPassRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CatPassRules"))
local CatRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CatRules"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local PictureReady = require(script.Parent:WaitForChild("HUD"):WaitForChild("PictureReady"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local PreloadRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PreloadRules"))
local ShopPageRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShopPageRules"))
local WashTidyRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WashTidyRules"))

local Preload = {}

Preload.FLAG = PreloadRules.FLAG
Preload.WARM_SECONDS = PreloadRules.WARM_SECONDS

local began = os.clock() -- the client's start
local started = false
local fetched: { [string]: boolean } = {} -- (windowPreload) ids already asked for, so none is fetched twice

-- Draws each of `ids` at 1 px, all but see-through, in a HUD layer `name` under everything, for `seconds` (nil: always).
local function warm(ids: { string }, name: string, seconds: number?)
	local player = Players.LocalPlayer
	local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil or #ids == 0 then
		return
	end
	local layer = Instance.new("ScreenGui")
	layer.Name = name
	layer.ResetOnSpawn = false
	layer.IgnoreGuiInset = true
	layer.DisplayOrder = -1000
	for _, id in ids do
		local label = Instance.new("ImageLabel")
		label.Name = "Warm"
		label.BackgroundTransparency = 1
		label.BorderSizePixel = 0
		label.Size = UDim2.fromOffset(1, 1)
		label.ImageTransparency = 0.99
		label.Active = false
		label.Image = id
		label.Parent = layer
	end
	layer.Parent = playerGui
	if seconds then
		task.delay(seconds, function()
			layer:Destroy()
		end)
	end
end

-- (switch washTidy, issue 3893) the wash's own pictures stay drawn for the whole visit: the first Dry can come long
-- after WARM_SECONDS, and its picture was empty in the step list and on the wash bar while Roblox made it ready.
Preload.WASH_LAYER = "WashPictures"
local washWarm = false
local function warmWash()
	if not washWarm and LiveFlags.isOn(WashTidyRules.FLAG) then
		washWarm = true
		warm(WashTidyRules.pictureIds(Icons.IMAGES), Preload.WASH_LAYER, nil)
	end
end

-- Fetches `ids` as ImageLabels, BATCH at a time, BATCH_GAP seconds apart.
local function fetch(ids: { string })
	for _, id in ids do
		fetched[id] = true
	end
	for first = 1, #ids, PreloadRules.BATCH do
		local labels: { Instance } = {}
		for index = first, math.min(#ids, first + PreloadRules.BATCH - 1) do
			local label = Instance.new("ImageLabel")
			label.Image = ids[index]
			table.insert(labels, label)
		end
		pcall(ContentProvider.PreloadAsync, ContentProvider, labels)
		for _, label in labels do
			label:Destroy()
		end
		task.wait(PreloadRules.BATCH_GAP)
	end
end

-- (switch shopScroll, issue 5176) the Shop's pictures below its first view stay drawn for the whole visit, so the first
-- scroll never waits for Roblox to make one ready.
Preload.SHOP_LAYER = "ShopPictures"
local function warmShop()
	local ids = PreloadRules.pageList(Icons.IMAGES, CatPassRules.now())
	local missing: { string } = {}
	for _, id in ids do
		if not fetched[id] then
			table.insert(missing, id)
		end
	end
	fetch(missing)
	warm(ids, Preload.SHOP_LAYER, nil)
end

-- (switch windowPreload, issue 3649) once the join batch is in: every other clean portrait and pet picture the windows
-- draw, then each player's Town map face, and the face of each player who joins later.
local function preloadWindows(loaded: { [string]: boolean })
	task.wait(PreloadRules.IDLE_WAIT)
	local faces: { string } = {}
	for _, player in Players:GetPlayers() do
		table.insert(faces, PreloadRules.face(player.UserId))
	end
	Players.PlayerAdded:Connect(function(player: Player)
		fetch({ PreloadRules.face(player.UserId) })
	end)
	fetch(faces)
	fetch(PreloadRules.windowList(Portraits.IMAGES, loaded))
end

-- (switch windowPreload, issue 3649) the waiting cats' faces as the Queue window and the HUD's waiting faces draw them,
-- at each cat's dirt level, fetched as soon as the line changes rather than when the window opens. Dirt level faces are
-- 432 pictures, too many to fetch all at join, so only the ones in the line are. `cards` holds QueueViewRules cards.
function Preload.cats(cards: { { cat: string, dirt: number? } })
	if not LiveFlags.isOn(PreloadRules.WINDOW_FLAG) then
		return
	end
	local ids: { string } = {}
	for _, card in cards do
		local id = Portraits.imageFor(card.cat, card.dirt)
		if id ~= "" and not fetched[id] then
			fetched[id] = true
			table.insert(ids, id)
		end
	end
	if #ids > 0 then
		task.spawn(fetch, ids)
	end
end

-- (skipNow, issue 4178) Yields until the world has had its turn at Roblox's downloads (PreloadRules.worldHad), so the
-- player's spa is not drawn late behind hundreds of menu pictures.
local function worldFirst()
	local loadedAt: number? = nil
	while true do
		local now = os.clock()
		-- a place that cannot say (a test place) counts as loaded with nothing left, as AdHold does
		local known, said = pcall(function(): boolean
			return game:IsLoaded()
		end)
		local loaded = not known or said == true
		if loaded and loadedAt == nil then
			loadedAt = now
		end
		local read, size = pcall(function(): any
			return (ContentProvider :: any).RequestQueueSize
		end)
		local queue: any = if known and read then size else 0
		local since = if loadedAt then now - loadedAt else nil
		if PreloadRules.worldHad(loaded, queue, since, now - began) then
			return
		end
		task.wait(0.1)
	end
end

-- Starts the preload once, in the background, after the switches are read. Does nothing with the switch off.
function Preload.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		LiveFlags.waitForRead()
		PictureReady.wait(PreloadRules.HUD_ALONE) -- (hudReady) the HUD's own pictures come before the wash's
		warmWash()
		ReplicatedStorage
			:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. WashTidyRules.FLAG)
			:Connect(warmWash)
	end)
	task.spawn(function()
		LiveFlags.waitForRead()
		if not LiveFlags.isOn(Preload.FLAG) then
			return
		end
		local shop = LiveFlags.isOn(PreloadRules.SHOP_FLAG) -- (shopOnly, issue 2314) the Shop's pictures first
		local hud = LiveFlags.isOn(PreloadRules.HUD_FLAG) -- (hudDeclutter, issue 2713) the HUD's own pictures first
		warm(
			PreloadRules.warmList(Icons.IMAGES, Portraits.IMAGES, shop, hud),
			"PreloadWarm",
			Preload.WARM_SECONDS
		)
		PictureReady.wait(PreloadRules.HUD_ALONE) -- (hudReady) the HUD's own pictures first, with nothing beside them
		if LiveFlags.isOn(PreloadRules.NOW_FLAG) then
			worldFirst() -- (skipNow) then the world, then the menus' pictures
		end
		local labels: { Instance } = {}
		-- the cats in play, the commonest first: PreloadRules.CATS of them load ahead, the rest when first drawn
		local prefer: { string } = {}
		local roster = CatRules.roster()
		for _, rarity in { "Common", "Uncommon", "Rare", "Epic", "Legendary" } do
			local cats: { string } = roster[rarity] or {}
			for _, cat in cats do
				table.insert(prefer, cat)
			end
		end
		local cards = ShopPageRules.on(LiveFlags.isOn) -- the big pictures of the Shop's one page
		for _, id in PreloadRules.order(Icons.IMAGES, Portraits.IMAGES, prefer, shop, hud, cards) do
			local label = Instance.new("ImageLabel")
			label.Image = id
			table.insert(labels, label)
		end
		pcall(ContentProvider.PreloadAsync, ContentProvider, labels)
		local loaded: { [string]: boolean } = {}
		for _, label in labels do
			loaded[(label :: ImageLabel).Image] = true
			fetched[(label :: ImageLabel).Image] = true
			label:Destroy()
		end
		if cards and LiveFlags.isOn(PreloadRules.SCROLL_FLAG) then
			warmShop()
		end
		if LiveFlags.isOn(PreloadRules.WINDOW_FLAG) then
			preloadWindows(loaded)
		end
	end)
end

return Preload
