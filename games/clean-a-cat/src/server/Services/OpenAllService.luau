--!strict
-- OpenAllService: Open all in the Crates window (OpenAllRules, switch crateOpenAll, issue 4589).
--   OpenAllCrates()   the player's own tap. The server checks: switch on, save loaded, crates held. It opens up to
--                     OpenAllRules.MAX of them, pet crates first (PetService.openAll, the same roll, chances and luck
--                     counter as one open), then Decor Crates (DecorCrateService.openAll), then Cosmetic Crates
--                     (CosmeticCrateService.openAll, switch cosmeticCrates), and sends one summary back
--                     as AllCratesOpened. Nothing is bought, and nothing the client says is read.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OpenAllRules = require(Shared:WaitForChild("OpenAllRules"))

local CosmeticCrateService = require(script.Parent:WaitForChild("CosmeticCrateService"))
local DecorCrateService = require(script.Parent:WaitForChild("DecorCrateService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PetService = require(script.Parent:WaitForChild("PetService"))

local OpenAllService = {}

local function onOpenAll(player: Player)
	if not LiveFlags.isOn(OpenAllRules.FLAG) then
		return
	end
	local pets, opened = PetService.openAll(player, OpenAllRules.MAX)
	local decor, coins, decorOpened = DecorCrateService.openAll(player, OpenAllRules.MAX - opened)
	opened += decorOpened
	local looks, lookCoins, looksOpened, built =
		CosmeticCrateService.openAll(player, OpenAllRules.MAX - opened)
	opened += looksOpened
	table.move(built, 1, #built, #decor + 1, decor) -- (oneLookCrate) decor from a Cosmetic Crate
	if opened == 0 then
		return
	end
	NetService.fire(player, OpenAllRules.OPENED, {
		opened = opened,
		left = PetService.cratesHeld(player)
			+ DecorCrateService.held(player)
			+ CosmeticCrateService.held(player),
		pets = pets,
		decor = decor,
		coins = coins + lookCoins,
		looks = looks,
	})
end

function OpenAllService.Init(_services: { [string]: any }) end

function OpenAllService.Start()
	NetService.on(OpenAllRules.REMOTE, { perSecond = 0.5, burst = 1 }, onOpenAll)
end

return OpenAllService
