--!strict
-- Preload (switch firstPreload, issue 1183): fetches the first session's pictures as the HUD starts, so a card never
-- draws a blank frame while its image comes down. Sync's smoke on e4bc0f9 saw the "Meet Suds!" portrait and its icons,
-- and the Starter ad's pack picture, blank for about 1 s the first time they showed. First the pictures the opening
-- shows (Suds, the starter pet, every HUD and card icon), then the cats' clean portraits for the first recaps. It
-- preloads ImageLabels that are never parented, never the bare "rbxassetid://" strings (Icons.check says why).
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))

local Preload = {}

Preload.FLAG = "firstPreload"
Preload.FIRST = { "Suds", "Midas" } -- the portraits the opening shows (Meet Suds!, the Starter pack's pet)

local started = false

-- The images in the order they load: the opening's portraits, every icon by name, then each cat's clean portrait.
-- Empty ids (no upload yet) and repeats are left out.
function Preload.order(icons: { [string]: string }, portraits: { [string]: string }): { string }
	local list: { string } = {}
	local seen: { [string]: boolean } = {}
	local function add(id: string?)
		if id and id ~= "" and not seen[id] then
			seen[id] = true
			table.insert(list, id)
		end
	end
	for _, name in Preload.FIRST do
		add(portraits[name])
	end
	local iconNames: { string } = {}
	for name in icons do
		table.insert(iconNames, name)
	end
	table.sort(iconNames)
	for _, name in iconNames do
		add(icons[name])
	end
	local cats: { string } = {}
	for name in portraits do
		if not string.find(name, "_", 1, true) then
			table.insert(cats, name)
		end
	end
	table.sort(cats)
	for _, name in cats do
		add(portraits[name])
	end
	return list
end

-- Starts the preload once, in the background, after the switches are read. Does nothing with the switch off.
function Preload.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		LiveFlags.waitForRead()
		if not LiveFlags.isOn(Preload.FLAG) then
			return
		end
		local labels: { Instance } = {}
		for _, id in Preload.order(Icons.IMAGES, Portraits.IMAGES) do
			local label = Instance.new("ImageLabel")
			label.Image = id
			table.insert(labels, label)
		end
		pcall(ContentProvider.PreloadAsync, ContentProvider, labels)
		for _, label in labels do
			label:Destroy()
		end
	end)
end

return Preload
