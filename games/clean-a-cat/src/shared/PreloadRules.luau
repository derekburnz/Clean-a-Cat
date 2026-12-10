--!strict
-- PreloadRules (switch firstPreload, issue 1183): which pictures UI/Preload fetches as the HUD starts, in what order,
-- and which of them it keeps drawn through the opening so their first real draw is never blank.
local StarterViewRules = require(script.Parent:WaitForChild("StarterViewRules"))

local PreloadRules = {}

PreloadRules.FLAG = "firstPreload"
PreloadRules.FIRST = { "Suds", "Midas" } -- the portraits the opening shows (Meet Suds!, the Starter pack's pet)

-- Icons the opening's cards draw: the Meet Suds! card's stars, rows and coins, and the Starter ad's pictures.
PreloadRules.WARM_ICONS = {
	"Star",
	"Coins",
	"Paw",
	"Heart",
	"Sparkle",
	"Station",
	"Mud",
	"Bow",
	"Sponge",
	"ShopGoldenSponge",
	"ShopBuilder2",
	StarterViewRules.PET_ICON,
}
PreloadRules.WARM_SECONDS = 300

-- (switch shopOnly, issue 2314; Derek 2026-12-08: "a lot of the passes are fuzzy and loading when I go to open shop for
-- the first time") the Shop's pictures: every pass, the Starter Pack, a crate, the tab pictures and the marks on the
-- cards. With `shop` they load right after the opening's portraits and stay warm with the opening's icons, so the
-- first Shop open draws them sharp.
PreloadRules.SHOP_FLAG = "shopOnly"
PreloadRules.SHOP_ICONS = {
	"ShopCoins2x",
	"ShopCoins3x",
	"ShopCoins4x",
	"ShopEveryPass",
	"ShopCatPass", -- the CatPass card and tab (issue 2720)
	"ShopBuilder2",
	"ShopGoldenSponge",
	"ShopExtraWorker",
	"ShopPetSlot2",
	StarterViewRules.PET_ICON,
	"Crate",
	"Shop",
	"Star",
	"Crown",
	"Coins",
	"Paw",
	"Gift",
	"Lock",
	"Check",
}
-- (switch hudDeclutter, issue 2713; Derek 2026-12-10: "the ui button icon ... takes too long to load sometimes") the
-- HUD's own pictures: the round icon row, the quick menu and the coins. With `hud` they load right after the opening's
-- portraits and stay warm with the opening's icons, so no HUD button pops in late.
PreloadRules.HUD_FLAG = "hudDeclutter"
PreloadRules.HUD_ICONS = {
	"Settings",
	"Quests",
	"CatPassTicket",
	"Calendar",
	"Pets",
	"Bow",
	"Index",
	"Shop",
	"Build",
	"TabUpgrades",
	"Helpers",
	"Gift",
	"Coins",
	"Friends",
}
-- How many cats' clean portraits load ahead when the caller names the cats to prefer. The group upload of 2026-12-07
-- took the table from about 50 clean portraits to over 130 (512 px each): fetching them all at join is a lot of data
-- and picture memory for a phone, so the commonest cats load ahead and the rest load when first drawn.
PreloadRules.CATS = 48

-- The opening's pictures, by id: the FIRST portraits and the WARM_ICONS (and with `shop` the SHOP_ICONS). Empty ids
-- and repeats are left out.
function PreloadRules.warmList(
	icons: { [string]: string },
	portraits: { [string]: string },
	shop: boolean?,
	hud: boolean?
): { string }
	local list: { string } = {}
	local seen: { [string]: boolean } = {}
	local function add(id: string?)
		if id and id ~= "" and not seen[id] then
			seen[id] = true
			table.insert(list, id)
		end
	end
	for _, name in PreloadRules.FIRST do
		add(portraits[name])
	end
	if hud then
		for _, name in PreloadRules.HUD_ICONS do
			add(icons[name])
		end
	end
	for _, name in PreloadRules.WARM_ICONS do
		add(icons[name])
	end
	if shop then
		for _, name in PreloadRules.SHOP_ICONS do
			add(icons[name])
		end
	end
	return list
end

-- The images in the order they load: the opening's portraits, every icon by name, then each cat's clean portrait.
-- Empty ids (no upload yet) and repeats are left out. With `prefer` (cat names, the likeliest to be seen first) only
-- those cats' portraits follow the icons, in that order, CATS of them at most. With `shop` the SHOP_ICONS come right
-- after the opening's portraits, before the other icons; with `hud` the HUD_ICONS come before those.
function PreloadRules.order(
	icons: { [string]: string },
	portraits: { [string]: string },
	prefer: { string }?,
	shop: boolean?,
	hud: boolean?
): { string }
	local list: { string } = {}
	local seen: { [string]: boolean } = {}
	local function add(id: string?)
		if id and id ~= "" and not seen[id] then
			seen[id] = true
			table.insert(list, id)
		end
	end
	for _, name in PreloadRules.FIRST do
		add(portraits[name])
	end
	if hud then
		for _, name in PreloadRules.HUD_ICONS do
			add(icons[name])
		end
	end
	if shop then
		for _, name in PreloadRules.SHOP_ICONS do
			add(icons[name])
		end
	end
	local iconNames: { string } = {}
	for name in icons do
		table.insert(iconNames, name)
	end
	table.sort(iconNames)
	for _, name in iconNames do
		add(icons[name])
	end
	if prefer then
		local count = 0
		for _, name in prefer do
			if count >= PreloadRules.CATS then
				break
			end
			local id: string? = portraits[name]
			if id and id ~= "" and not seen[id] then
				add(id)
				count += 1
			end
		end
		return list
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

return table.freeze(PreloadRules)
