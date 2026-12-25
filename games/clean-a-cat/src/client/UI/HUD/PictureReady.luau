--!strict
-- PictureReady (switch hudReady, issue 3872; Derek 2026-12-22: "my ui buttons was empty and is slowly loading in...
-- this should never happen"): fetches the HUD's own pictures (PreloadRules.hudList) before anything else and says when
-- every one of them can be drawn. Each is drawn 1 px and all but see-through in a layer under everything, because
-- Roblox reports a picture ready only once it is on screen and because a drawn picture stays ready to draw. Until then
-- the menu buttons and the loading screen wait, PreloadRules.HUD_HOLD seconds at most. A picture that fails counts as
-- done: Icons draws its stand-in.
-- (issue 3999) Roblox turns IsLoaded true with no changed signal, so each picture is looked at every frame until it is
-- in (Icons.whenIn); waiting on the signal counted none, and every join waited the full HUD_HOLD. Turning the switch
-- off drops the layer and what was counted; turning it on again fetches afresh.
--   PictureReady.start(playerGui)  once at UI.init; does nothing while the switch is off
--   PictureReady.held()            true while the HUD's pictures are still awaited
--   PictureReady.whole()           (loadWhole, issue 4555) whether every one is in, however long it takes; true with the
--                                  switch off
--   PictureReady.has(image)        whether this picture is in
--   PictureReady.late(image)       whether its place needs a stand-in: the switch on and the picture not in
--   PictureReady.wait(seconds)     yields until held() ends, `seconds` at most
--   PictureReady.onChanged(fn)     fn() when held() may have changed
--   PictureReady.force(on)         the UI gate's scene: held or not whatever has loaded; nil gives it back
--   PictureReady.skip()            (skipNow, issue 4178) the loading screen's Skip: held() ends now, wait() does not
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PreloadRules = require(Shared:WaitForChild("PreloadRules"))

local Icons = require(script.Parent:WaitForChild("Icons"))

local PictureReady = {}

local ATTRIBUTE = LiveFlags.ATTRIBUTE_PREFIX .. PreloadRules.READY_FLAG
local began = os.clock() -- the client's start: the hold is counted from here
local started = false
local allIn = false
local layerNow: ScreenGui? = nil -- the 1 px pictures of the fetch that counts
local forced: boolean? = nil
local skipped = false -- (skipNow) the player pressed Skip: nothing on screen is held for the pictures any more
local loaded: { [string]: boolean } = {}
local listeners: { () -> () } = {}

local function on(): boolean
	return LiveFlags.isOn(PreloadRules.READY_FLAG)
end

local function changed()
	for _, fn in listeners do
		task.spawn(fn)
	end
end

-- Whether the pictures themselves are still on their way (or the hold's time is not up), Skip or no Skip.
local function awaited(): boolean
	if not on() then
		return false
	end
	if forced ~= nil then
		return forced
	end
	return PreloadRules.hudHeld(allIn, os.clock() - began)
end

function PictureReady.held(): boolean
	return not skipped and awaited()
end

function PictureReady.whole(): boolean
	if not on() then
		return true
	end
	if forced ~= nil then
		return not forced
	end
	return allIn
end

function PictureReady.has(image: string): boolean
	return loaded[image] == true
end

-- Whether a HUD place should show a stand-in for `image` while it is not drawn: the switch on, the picture not in.
function PictureReady.late(image: string): boolean
	return on() and not PictureReady.has(image)
end

function PictureReady.wait(seconds: number)
	local deadline = os.clock() + seconds
	-- (skipNow) the pictures' head start over the rest of the preload stays after a Skip
	while awaited() and os.clock() < deadline do
		task.wait(0.05)
	end
end

function PictureReady.onChanged(fn: () -> ())
	table.insert(listeners, fn)
end

function PictureReady.force(value: boolean?)
	forced = value
	skipped = false
	changed()
end

-- (skipNow, issue 4178) The player pressed the loading screen's Skip: the buttons show now, each late picture under
-- its stand-in. The fetch goes on, and the rest of the join preload still waits for it (PictureReady.wait).
function PictureReady.skip()
	if skipped then
		return
	end
	skipped = true
	changed()
end

local function fetch(playerGui: Instance)
	local ids = PreloadRules.hudList(Icons.IMAGES)
	local left = #ids
	local layer = Instance.new("ScreenGui")
	layer.Name = "HudPictures"
	layer.ResetOnSpawn = false
	layer.IgnoreGuiInset = true
	layer.DisplayOrder = -1000
	layerNow = layer
	local function done(id: string)
		if loaded[id] or layerNow ~= layer then
			return -- counted, or a fetch the switch has dropped since
		end
		loaded[id] = true
		left -= 1
		if left == 0 then
			allIn = true
			changed()
		end
	end
	local labels: { ImageLabel } = {}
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
		table.insert(labels, label)
	end
	layer.Parent = playerGui
	for index, label in labels do
		local id = ids[index]
		Icons.whenIn(label, function()
			done(id)
		end)
		task.spawn(function()
			if Icons.check(label, id, ContentProvider :: any) then
				done(id) -- it will never come: its stand-in is drawn, nothing waits for it
			end
		end)
	end
	-- the hold ends by itself: whoever waits draws again then
	task.delay(math.max(0, PreloadRules.HUD_HOLD - (os.clock() - began)) + 0.05, changed)
end

function PictureReady.start(playerGui: Instance)
	local function go()
		if not started and on() then
			started = true
			fetch(playerGui)
		elseif started and not on() then
			started = false
			allIn = false
			skipped = false
			table.clear(loaded)
			if layerNow then
				layerNow:Destroy()
				layerNow = nil
			end
		end
	end
	ReplicatedStorage:GetAttributeChangedSignal(ATTRIBUTE):Connect(function()
		go()
		changed()
	end)
	go()
end

return PictureReady
