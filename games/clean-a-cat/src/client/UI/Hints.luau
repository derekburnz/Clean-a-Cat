--!strict
-- Hints: the Settings switch "Hints" (switch hintsToggle, issue 2777). Derek, 2026-12-10: "remove highlights/tutorial
-- highlights can also make this a toggle setting will be good for experienced players and videos".
--
-- Each guide piece is tagged where it is made (Hints.mark): the yellow bow ghost and its outline (Spa/BowGuide), the
-- bow table's outline and ring (Spa/BowTable), the paw ring (ScrubController), the first crate's glow and words
-- (CrateController), the pointing hand on the cat (HUD/PressHint), the show-how finger (HUD/ShowHow), the hand over a
-- prompt pill (PillPointerController) and the stuck pointer (UI/StuckPointer). While the switch is on and the player
-- has Hints off, every tagged piece is off on this device:
--   * a Highlight, BillboardGui, ScreenGui or SurfaceGui gets Enabled false; if its owner sets it true meanwhile it is
--     switched off again, and it gets that back when Hints come back on;
--   * a Model (the bow ghost) has every part and decal in it hidden with LocalTransparencyModifier.
-- Client only and cosmetic: nothing is sent and nothing is destroyed, so a guide's own code runs as before and a step
-- still ends on the player's own press. Hints on (the default) or the switch off: nothing changes.
--
--   Hints.FLAG                 the switch key
--   Hints.TAG                  the CollectionService tag on guide pieces
--   Hints.mark(item)           tags `item` as a guide piece (any time; it goes off at once while Hints are off)
--   Hints.set(shown)           the player's choice (SettingsController, from SettingsRules' `hints`)
--   Hints.shown() -> boolean   whether guides show now
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local Hints = {}

Hints.FLAG = "hintsToggle"
Hints.TAG = "CleanACat_Hint"

local ENABLED_CLASSES = { "Highlight", "LayerCollector" } -- LayerCollector: ScreenGui, BillboardGui, SurfaceGui

local choice = true -- the player's Hints switch
local started = false
local quiet = false -- guides are off now
-- each item switched off here, with the Enabled it should get back
local wanted: { [Instance]: boolean } = {}
local watch: { [Instance]: RBXScriptConnection } = {}
-- each part or decal hidden here, with the LocalTransparencyModifier it had
local hidden: { [Instance]: number } = {}

local function enabledKind(item: Instance): boolean
	for _, name in ENABLED_CLASSES do
		if item:IsA(name) then
			return true
		end
	end
	return false
end

local function hidePiece(piece: Instance)
	if hidden[piece] ~= nil then
		return
	end
	if piece:IsA("BasePart") then
		local part = piece :: BasePart
		hidden[piece] = part.LocalTransparencyModifier
		part.LocalTransparencyModifier = 1
	elseif piece:IsA("Decal") then
		local decal = piece :: any
		hidden[piece] = decal.LocalTransparencyModifier
		decal.LocalTransparencyModifier = 1
	end
end

local function quietOne(item: Instance)
	if enabledKind(item) then
		if wanted[item] ~= nil then
			return
		end
		local it: any = item
		wanted[item] = it.Enabled == true
		it.Enabled = false
		-- its owner may switch it on meanwhile: off again, and it gets that back at the end
		local conn: RBXScriptConnection = it:GetPropertyChangedSignal("Enabled"):Connect(function()
			if it.Enabled == true and quiet then
				wanted[item] = true
				it.Enabled = false
			end
		end)
		watch[item] = conn
	elseif item:IsA("Model") then
		hidePiece(item)
		for _, piece in item:GetDescendants() do
			hidePiece(piece)
		end
		watch[item] = item.DescendantAdded:Connect(function(piece: Instance)
			if quiet then
				hidePiece(piece)
			end
		end)
	end
end

local function restoreOne(item: Instance)
	local conn = watch[item]
	if conn then
		conn:Disconnect()
		watch[item] = nil
	end
	local was = wanted[item]
	if was ~= nil then
		wanted[item] = nil
		if item.Parent ~= nil then
			(item :: any).Enabled = was
		end
	end
	if item:IsA("Model") then
		for piece, modifier in hidden do
			if piece == item or piece:IsDescendantOf(item) or piece.Parent == nil then
				hidden[piece] = nil
				if piece.Parent ~= nil then
					(piece :: any).LocalTransparencyModifier = modifier
				end
			end
		end
	end
end

local function sync()
	local now = started and LiveFlags.isOn(Hints.FLAG) and not choice
	if now == quiet then
		return
	end
	quiet = now
	for _, item in CollectionService:GetTagged(Hints.TAG) do
		if quiet then
			quietOne(item)
		else
			restoreOne(item)
		end
	end
	if not quiet then
		-- anything left (an item untagged or gone meanwhile)
		for item in wanted do
			restoreOne(item)
		end
		for piece, modifier in hidden do
			hidden[piece] = nil
			if piece.Parent ~= nil then
				(piece :: any).LocalTransparencyModifier = modifier
			end
		end
	end
end

local function start()
	if started then
		return
	end
	started = true
	CollectionService:GetInstanceAddedSignal(Hints.TAG):Connect(function(item: Instance)
		if quiet then
			quietOne(item)
		end
	end)
	CollectionService:GetInstanceRemovedSignal(Hints.TAG):Connect(function(item: Instance)
		restoreOne(item)
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. Hints.FLAG)
		:Connect(sync)
end

function Hints.mark(item: Instance)
	start()
	if not CollectionService:HasTag(item, Hints.TAG) then
		CollectionService:AddTag(item, Hints.TAG)
	end
end

function Hints.set(shown: boolean)
	start()
	choice = shown
	sync()
end

function Hints.shown(): boolean
	return not quiet
end

return Hints
