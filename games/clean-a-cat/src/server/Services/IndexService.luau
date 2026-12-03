--!strict
-- IndexService: the Cat Index stamps in the save (save.index) and the full set bonus (save.indexBonusPaid).
-- SpaService stamps Washed when a cat comes back clean and WindowService stamps Resident when a stray moves in.
-- The client only shows what the server sends (CatIndex). Behind the LiveFlags switch `catIndex`.
-- A special visitor's cat (CatRules.SPECIAL_CATS) is stamped on its own page: its notice counts the special cats
-- ("New special cat: Sherbet (2 of 10)") and it never counts toward the main set or its bonus.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local IndexRules = require(Shared:WaitForChild("IndexRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SaveKeep = require(Shared:WaitForChild("SaveKeep"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local FLAG = "catIndex"

local IndexService = {}

local function isCat(name: string): boolean
	return CatRules.rarityOf(name) ~= nil
end

local function allCats(): { string }
	local cats = {}
	for _, rarity in CatRules.RARITIES do
		for _, name in CatRules.roster()[rarity] do
			table.insert(cats, name)
		end
	end
	return cats
end

-- (saveKeep) A stamp entry for a name that is no cat of this server's.
local function isStranger(name: string, entry: unknown): boolean
	return IndexRules.isStranger(name, entry, isCat)
end

-- Sends the whole index: { [cat]: { washed, resident } } for the stamped cats.
function IndexService.send(player: Player)
	local save = DataService.get(player)
	if save == nil then
		return
	end
	NetService.fire(player, "CatIndex", IndexRules.clean(save.index, isCat))
end

-- Stamps `cat` for the player. A new stamp is saved and sent; a full set of Washed stamps pays the bonus once.
-- Returns true when the stamp is new (the recap card's New! chip).
function IndexService.stamp(player: Player, cat: string, stamp: IndexRules.Stamp): boolean
	if not LiveFlags.isOn(FLAG) or not isCat(cat) then
		return false
	end
	local save = DataService.get(player)
	if save == nil then
		return false
	end
	-- Rewrite the index from its checked entries, so a broken entry never stays in the save.
	local index = IndexRules.clean(save.index, isCat)
	if LiveFlags.isOn(SaveKeep.FLAG) then
		-- (saveKeep) a stamp for a cat this server does not know (a newer server's) stays in the save as it is.
		-- Everything here reads the index by the names of cats it knows, so it is never counted, shown or paid.
		SaveKeep.putBack(index, save.index, isStranger)
	end
	save.index = index
	if not IndexRules.stamp(index, cat, stamp) then
		return false
	end
	IndexService.send(player)
	local cats = allCats()
	local shown = CatRules.displayName(cat)
	-- a special visitor's cat has its own page and never counts toward the main set (issue 524)
	local set = if CatRules.isSpecial(cat) then CatRules.SPECIAL_CATS else cats
	local count = `({IndexRules.washedCount(index, set)} of {#set})`
	NetService.notice(
		player,
		if stamp ~= "washed"
			then `{shown} got a Resident stamp`
			elseif set ~= cats then `New special cat: {shown} {count}`
			else `New in the Cat Index: {shown} {count}`
	)
	if not save.indexBonusPaid and IndexRules.complete(index, cats) then
		save.indexBonusPaid = true
		save.coins += IndexRules.BONUS_COINS
		WalletService.show(player)
		NetService.notice(player, `Cat Index complete! +{IndexRules.BONUS_COINS} coins`)
		Telemetry.economy(
			player,
			"coins",
			"source",
			IndexRules.BONUS_COINS,
			save.coins,
			"Gameplay",
			"index_bonus"
		)
	end
	return true
end

function IndexService.Init(_services: { [string]: any }) end

function IndexService.Start()
	DataService.onLoaded:Connect(function(player: Player)
		if LiveFlags.isOn(FLAG) then
			IndexService.send(player)
		end
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FLAG)
		:Connect(function()
			if LiveFlags.isOn(FLAG) then
				for _, player in game:GetService("Players"):GetPlayers() do
					IndexService.send(player)
				end
			end
		end)
end

return IndexService
