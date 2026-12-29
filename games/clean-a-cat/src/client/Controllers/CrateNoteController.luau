--!strict
-- CrateNoteController (switch crateNotes, issue 5137): watches the crates the player holds (the server's own counts, as
-- Player attributes) and gives each one that comes to UI/CrateNote. The first count of a visit is the save's, no news.
-- A town gift's roll shows the crate it gave, so that one gets no note.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local CrateNoteRules = require(Shared:WaitForChild("CrateNoteRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local DecorCrateRules = require(Shared:WaitForChild("DecorCrateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local TownGiftRules = require(Shared:WaitForChild("TownGiftRules"))

local CrateNote = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("CrateNote"))

local CrateNoteController = {}

local ROLL_WINDOW = 2 -- seconds between a gift's roll and its crate's count, whichever lands first

local player = Players.LocalPlayer
local rolled: { [string]: number } = {} -- os.clock() a gift's roll gave a crate of this kind, its count still to come

local function watch(kind: string, attribute: string)
	local last: unknown = player:GetAttribute(attribute)
	player:GetAttributeChangedSignal(attribute):Connect(function()
		local now: unknown = player:GetAttribute(attribute)
		local more = CrateNoteRules.more(last, now)
		last = now
		if more <= 0 or not LiveFlags.isOn(CrateNoteRules.FLAG) then
			return
		end
		local at: number? = rolled[kind]
		rolled[kind] = nil
		if at and os.clock() - at < ROLL_WINDOW then
			more -= 1
		end
		CrateNote.add(kind, more)
	end)
end

function CrateNoteController.Start()
	for _, kind in CrateRules.KINDS do
		watch(kind, CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind)
	end
	watch(CosmeticCrateRules.KIND, CosmeticCrateRules.ATTRIBUTE)
	watch(DecorCrateRules.NAME, DecorCrateRules.ATTRIBUTE)
	Remotes.event(TownGiftRules.REMOTE).OnClientEvent:Connect(function(rawId: unknown)
		local reward = TownGiftRules.byId(rawId)
		if reward == nil then
			return
		end
		local kind = if reward.cosmetic then CosmeticCrateRules.KIND else reward.crate
		if kind == nil then
			return
		end
		if not CrateNote.take(kind, 1) then
			rolled[kind] = os.clock()
		end
	end)
end

return CrateNoteController
