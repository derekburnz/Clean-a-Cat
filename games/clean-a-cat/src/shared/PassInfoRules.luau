--!strict
-- PassInfoRules (issue 3388, switch passInfo): the words and pictures behind the "i" on every pass and pack card in the
-- Shop. Derek, 2026-12-16: "add info buttons for all passes with better descriptions or showing what you get in
-- images". A pass or pack card's "i" opens the Shop's info card; with passInfo on that card has a row of pictures of
-- what you get (the same uploaded pictures the Looks and Shop screens use) and a few plain lines. A pack's lines name
-- its looks and say it is looks only: no coins, no luck, nothing random (monetization-policy). The price and the buy
-- button stay on the card, never on the info card. Pure, so tests/specs/PassInfoRules.spec.luau covers it.
local AllPassesRules = require(script.Parent:WaitForChild("AllPassesRules"))
local BuilderGoneRules = require(script.Parent:WaitForChild("BuilderGoneRules"))
local LooksPackRules = require(script.Parent:WaitForChild("LooksPackRules"))
local PassWearRules = require(script.Parent:WaitForChild("PassWearRules"))
local SaleRules = require(script.Parent:WaitForChild("SaleRules"))

local PassInfoRules = {}

PassInfoRules.FLAG = "passInfo"
PassInfoRules.MAX_LINES = 4
PassInfoRules.MAX_PICS = 7

export type Pic = { icon: string, label: string } -- an Icons name and the short word under it
export type Info = { lines: { string }, pics: { Pic } }

local function pic(icon: string, label: string): Pic
	return { icon = icon, label = label }
end

local PASS_INFO: { [string]: Info } = {
	DoubleCoins = {
		lines = {
			"Every cat you wash by hand pays double coins.",
			"It pays on every hand wash, from your first one on.",
		},
		pics = { pic("ShopCoins2x", "2x coins") },
	},
	TripleCoins = {
		lines = {
			"Every cat you wash by hand pays triple coins.",
			"You can buy it once you own 2x Coins. It takes the place of 2x.",
		},
		pics = { pic("ShopCoins3x", "3x coins") },
	},
	QuadCoins = {
		lines = {
			"Every cat you wash by hand pays four times the coins.",
			"You can buy it once you own 3x Coins. It takes the place of 3x.",
		},
		pics = { pic("ShopCoins4x", "4x coins") },
	},
	SecondBuilder = {
		lines = {
			"A second builder works beside the first.",
			"Build a tub or station and a room at the same time.",
		},
		pics = { pic("ShopBuilder2", "2 builders") },
	},
	GoldenSponge = {
		lines = {
			"A golden sponge with gold bubbles in every scrub.",
			"More coins on every cat you wash by hand.",
			"Helpers' pay is not changed.",
		},
		pics = { pic("ShopGoldenSponge", "Golden sponge") },
	},
	Lou = {
		lines = {
			"A third helper with a wash stand of their own.",
			"They wash cats for you and pay you coins.",
		},
		pics = { pic("ShopExtraWorker", "Extra worker") },
	},
	SecondPetSlot = {
		lines = {
			"A second pet walks beside you.",
			"Every helper you hire gets a second pet too.",
			"More pets means more boosts.",
		},
		pics = { pic("ShopPetSlot2", "2nd pet") },
	},
}

-- The pictures of a pack's looks, in the order the pack lists them: pet outfits, face and back pieces, then spa looks.
local function packPics(pack: LooksPackRules.Pack): { Pic }
	local out: { Pic } = {}
	local function add(prefix: string, ids: { string })
		for _, id in ids do
			table.insert(out, pic(prefix .. id, PassWearRules.NAMES[id] or id))
		end
	end
	add("Outfit", pack.outfits)
	add("Outfit", pack.faces)
	add("Outfit", pack.backs)
	add("Theme", pack.themes)
	return out
end

local function packLines(pack: LooksPackRules.Pack): { string }
	local pets = #pack.outfits + #pack.faces + #pack.backs
	local lines: { string } = {
		`{pets} looks for your pets, worn right on the cat in Looks.`,
	}
	if #pack.themes > 0 then
		table.insert(lines, "A look for your whole spa: walls, signs and lights.")
	end
	table.insert(lines, "Looks only: no coins, no luck, nothing random.")
	table.insert(lines, "Buy once and keep them for good.")
	return lines
end

-- The info for a pass, a pack or Every Pass; nil for any other key (a crate has its own chance list). (builderGone,
-- issue 4735; `isOn` is LiveFlags.isOn) The Second Builder has none then, and is no picture of Every Pass's.
function PassInfoRules.infoOf(key: string, isOn: ((flag: string) -> boolean)?): Info?
	if BuilderGoneRules.gone(key, isOn) then
		return nil
	end
	local pass = PASS_INFO[key]
	if pass then
		return pass
	end
	local pack = LooksPackRules.packOf(key)
	if pack then
		return { lines = packLines(pack), pics = packPics(pack) }
	end
	if key == AllPassesRules.KEY then
		local pics: { Pic } = {}
		for _, passKey in { "QuadCoins", "SecondBuilder", "GoldenSponge", "Lou", "SecondPetSlot" } do
			local one = PASS_INFO[passKey]
			if one and one.pics[1] and not BuilderGoneRules.gone(passKey, isOn) then
				table.insert(pics, one.pics[1])
			end
		end
		return {
			lines = {
				"Every game pass in one buy, and every new pass later.",
				-- (issue 4615) the card's short tag has no room to say which prices the launch sale's saving counts
				if isOn ~= nil and SaleRules.running(isOn)
					then "The saving counts every pass at its regular price."
					else "The card shows what you save against buying each one.",
				"Passes you already own are left out of what you save.",
			},
			pics = pics,
		}
	end
	return nil
end

return PassInfoRules
