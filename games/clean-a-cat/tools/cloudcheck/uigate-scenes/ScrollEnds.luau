--!nocheck
-- ScrollEnds (issue 5336): the Market's cards (where Studio saw the fault) and the Looks window's Pet outfits with every
-- outfit owned, scrolled as a player does. The "more below" arrow shows at the top and part way, is gone at the list's very end, and is back at the top, whichever unit
-- the engine counts CanvasPosition in (Studio: on-screen px). The wash card's fade and bar: scene file RecapStars.
local h = ...

local function named(root, name)
	local found = root:FindFirstChild(name, true)
	assert(found, `ScrollEnds: no {name}`)
	return found
end

local function check(window, holderName, mustScroll)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local holder = named(if window then named(gui.HUD.Root, window) else gui.HUD.Root, holderName)
	local list = holder:FindFirstChildWhichIsA("ScrollingFrame")
	local mark = named(holder, "MoreBelow")
	local k = mark.AbsoluteSize.Y / 24
	local fails = {}
	for _, screenPx in { true, false } do
		h.UIShim.canvasInScreenPx = screenPx
		local reach = (list.AbsoluteCanvasSize.Y - list.AbsoluteWindowSize.Y)
			/ (if screenPx then 1 else k)
		if reach < 20 then
			assert(
				not mustScroll,
				`ScrollEnds: {holderName} does not scroll, so this look sees nothing`
			)
			break -- a tall window shows every row: nothing to scroll
		end
		for _, step in { { 0, true }, { 0.5, true }, { 1, false }, { 0, true } } do
			list.CanvasPosition = Vector2.new(0, reach * step[1])
			h.UIShim.advance(0.1)
			if mark.Visible ~= step[2] then
				table.insert(
					fails,
					`at {step[1]} of the list the arrow is {if mark.Visible then "there" else "gone"} (screen px: {screenPx}, scale {k})`
				)
			end
		end
	end
	h.UIShim.canvasInScreenPx = nil
	list.CanvasPosition = Vector2.zero
	assert(#fails == 0, `ScrollEnds: {table.concat(fails, "; ")}`)
end

return {
	scenes = {
		{
			"ScrollEndsMarket",
			function()
				for _, name in
					{ "townStall", "stallStock", "stallTrim", "marketRoom", "edgeRoom", "windowFit" }
				do
					h.flag(name, true)
				end
				h.UI.setCoins(4000)
				h.UI.setWashStage(nil)
				local tiles = {}
				for i = 1, 10 do
					table.insert(tiles, {
						slot = `s{i}`,
						name = `Cozy thing {i}`,
						say = "A cozy thing.",
						short = "A cozy thing",
						icon = "CrateBubble",
						rarity = "Rare",
						priceText = "400",
						afford = true,
						left = 1,
					})
				end
				h.UI.setStall({ next = "New stock 4:05", grid = true, trim = true, tiles = tiles })
				h.UI.open("Stall")
				h.UIShim.advance(3)
				check("Stall", "Slots", true)
			end,
		},
		{
			"ScrollEndsLooks",
			function()
				for _, name in
					{
						"edgeRoom",
						"cosmeticsMenu",
						"passWear",
						"collectionBonus",
						"looksClear",
						"windowFit",
					}
				do
					h.flag(name, true)
				end
				h.hud(true)
				local PassWearRules = h.UIShim.require("ReplicatedStorage.Shared.PassWearRules")
				local ViewRules = h.UIShim.require("ReplicatedStorage.Shared.CosmeticsViewRules")
				local wear = {
					owned = { outfit = table.clone(PassWearRules.ITEMS.outfit), theme = { "Mint" } },
					wear = { outfit = "SantaHat", theme = "Mint" },
				}
				local tiles = {}
				for _, tab in ViewRules.TABS do
					tiles[tab.kind] = ViewRules.tiles(tab.kind, wear, true)
				end
				h.UI.setCosmetics({ top = ViewRules.top(true, 5, wear), tiles = tiles })
				h.UI.open("Cosmetics")
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.CosmeticsWindow")
					.showTab("outfit")
				h.UIShim.advance(1)
				check(nil, "GridHolder")
			end,
		},
	},
}
