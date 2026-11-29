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

-- The opening's pictures, by id: the FIRST portraits and the WARM_ICONS. Empty ids and repeats are left out.
function PreloadRules.warmList(
	icons: { [string]: string },
	portraits: { [string]: string }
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
	for _, name in PreloadRules.WARM_ICONS do
		add(icons[name])
	end
	return list
end

-- The images in the order they load: the opening's portraits, every icon by name, then each cat's clean portrait.
-- Empty ids (no upload yet) and repeats are left out.
function PreloadRules.order(
	icons: { [string]: string },
	portraits: { [string]: string }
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

return table.freeze(PreloadRules)
