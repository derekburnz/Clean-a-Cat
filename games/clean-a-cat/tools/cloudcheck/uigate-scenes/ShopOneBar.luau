--!nocheck
-- ShopOneBar (issue 4493, switch shopOneBar): the Shop's tabs stand in one column down the left at every size. Fails
-- while two tabs share a row, when a tab is under a 44 px tap on a touch screen, and when five tabs (what the game
-- shows) do not all stand inside the bar. ShopOneBarMany puts the Boosts and Crates tabs back, more than a phone holds: the bar
-- scrolls there and the open tab stands in view.
local h = ...

local function look(trim: boolean)
	h.storeTabsState(true)
	for _, key in { "codes", "shopLook", "looksPacks", "catPass", "edgeRoom", "shopOneBar" } do
		h.flag(key, true)
	end
	h.flag("shopTrim", trim)
	-- a season, so the CatPass tab is its real sales page
	h.flag("catPassPaid", true)
	h.flag("passSales", true)
	h.UI.setCatPass({
		season = 1,
		daysLeft = 23,
		points = 640,
		level = 6,
		inLevel = 40,
		free = { ["1"] = true },
		paid = {},
		owned = false,
		paidOn = true,
	}, 199, true)
end

local function check(count: number, open: string, all: boolean)
	h.UIShim.advance(0.5)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local rail
	for _, piece in gui:GetDescendants() do
		if piece.Name == "Rail" and piece.Parent and piece:FindFirstChild("Featured") then
			rail = piece
		end
	end
	if rail == nil then
		error("ShopOneBar: no bar of tabs in the Shop")
	end
	local touch = game:GetService("UserInputService").TouchEnabled
	local top, foot = rail.AbsolutePosition.Y, rail.AbsolutePosition.Y + rail.AbsoluteSize.Y
	local seen, left = 0, nil
	for _, tab in rail:GetChildren() do
		if tab:IsA("TextButton") then
			seen += 1
			local at, size = tab.AbsolutePosition, tab.AbsoluteSize
			left = left or at.X
			if math.abs(at.X - left) > 1 then
				error(`ShopOneBar: the {tab.Name} tab stands beside the bar, in a second column`)
			end
			if touch and (size.X < 43.9 or size.Y < 43.9) then
				error(`ShopOneBar: the {tab.Name} tab is {size.X} x {size.Y}, under a 44 px tap`)
			end
			if (all or tab.Name == open) and (at.Y < top - 1 or at.Y + size.Y > foot + 1) then
				error(`ShopOneBar: the {tab.Name} tab is cut off by the bar`)
			end
		end
	end
	if seen ~= count then
		error(`ShopOneBar: {seen} tabs, not {count}`)
	end
end

local function scene(name: string, tab: string, trim: boolean)
	return {
		name,
		function()
			look(trim)
			h.UI.open("Shop")
			h.UI.showShopTab(tab)
			-- a dev size keeps every dev switch on, so shopTrim stays on there and the bar holds five
			local five = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags").isOn("shopTrim")
			check(if five then 5 else 7, tab, five)
		end,
	}
end

return {
	scenes = {
		scene("ShopOneBarFeatured", "Featured", true),
		scene("ShopOneBarPacks", "Packs", true),
		scene("ShopOneBarPasses", "Passes", true),
		scene("ShopOneBarCatPass", "CatPass", true),
		scene("ShopOneBarCodes", "Codes", true),
		scene("ShopOneBarMany", "Featured", false),
		scene("ShopOneBarManyLast", "Codes", false),
	},
}
