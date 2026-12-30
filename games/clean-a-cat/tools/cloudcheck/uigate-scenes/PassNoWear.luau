--!nocheck
-- PassNoWear (issue 5342, switch passNoWear): the CatPass with an outfit on, an outfit owned and a spa look owned.
-- Fails when one of their tiles is a button or says On, Wear or Use, when it lost its name or its tick, or when the bow
-- button of the outfits page shows.
local h = ...

local passed = false

local LOOKS = { "Bow tie", "Mint walls", "Sailor hat" } -- free ones: the paid row's change with the reward switches

local function open(scene, scrolled)
	for _, key in
		{
			"catPass",
			"catPassPaid",
			"catPassInfo",
			"passWear",
			"cosmeticsMenu",
			"passLayout",
			"passPanel",
			"passBright",
			"passKeep",
			"shortMenuFit",
			"windowFit",
			"passNoWear",
		}
	do
		h.flag(key, true)
	end
	passed = true
	h.UI.setPassWear({
		owned = { outfit = { "BowTie", "SailorHat" }, theme = { "Mint" } },
		wear = { outfit = "BowTie" },
	})
	local free, paid = {}, {}
	for level = 1, 30 do
		free[tostring(level)] = true
		paid[tostring(level)] = true
	end
	h.UI.setCatPass({
		season = 1,
		daysLeft = 23,
		points = 3000,
		level = 30,
		inLevel = 0,
		free = free,
		paid = paid,
		owned = true,
		paidOn = true,
	}, nil, true)
	h.UI.open("CatPass")
	h.UIShim.advance(2)
	local layer
	for _, item in game:GetService("Players").LocalPlayer.PlayerGui:GetDescendants() do
		if item.Name == "CatPass" and item:FindFirstChild("Holder") then
			layer = item
		end
	end
	if layer == nil then
		error(`{scene}: the window did not open`)
	end
	local tab = layer:FindFirstChild("WearTab", true)
	if tab and tab.Visible then
		error(`{scene}: the bow button shows`)
	end
	local found = {}
	for _, what in layer:GetDescendants() do
		local name = if what.Name == "What" then string.gsub(what.Text, "%s+", " ") else nil
		if name and table.find(LOOKS, name) then
			local tile = what.Parent
			found[name] = tile
			if tile:IsA("GuiButton") or tile:FindFirstChild("Tick") == nil then
				error(`{scene}: {name} is not a plain claimed tile`)
			end
		elseif what.Name == "Wear" then
			error(`{scene}: a tile has an On, Wear or Use button`)
		end
	end
	for _, name in LOOKS do
		if found[name] == nil then
			error(`{scene}: no tile says {name}`)
		end
	end
	if scrolled then
		local column = found[LOOKS[1]].Parent
		local track = layer:FindFirstChild("Track", true)
		track.CanvasPosition = Vector2.new(
			track.CanvasPosition.X + column.AbsolutePosition.X - track.AbsolutePosition.X,
			0
		)
		h.UIShim.advance(1)
	end
end

return {
	scenes = {
		{
			"PassNoWear",
			function()
				open("PassNoWear", false)
			end,
		},
		{
			"PassNoWearLooks", -- scrolled to the claimed looks
			function()
				open("PassNoWearLooks", true)
			end,
		},
	},
	close = function()
		if passed then
			passed = false
			h.UI.setPassWear(nil)
			h.UI.setCatPass(nil, nil, false)
		end
	end,
}
