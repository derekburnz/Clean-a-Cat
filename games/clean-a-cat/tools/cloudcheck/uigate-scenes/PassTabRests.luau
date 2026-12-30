--!nocheck
-- PassTabRests (issue 4804, switch passTabRests): the Shop with no CatPass season running. Fails when the CatPass tab
-- or card still shows, when the bar has a gap where the tab was, when the page shown is empty, and (Ended) when a
-- season that ends with the Shop open on that tab does not leave the player on Featured. PassTabRestsSeason is the
-- Shop while a season runs, its CatPass tab in place.
local h = ...

local CatPassRules = h.UIShim.require("ReplicatedStorage.Shared.CatPassRules")
local LiveFlags = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags")
local StoreTabRules = h.UIShim.require("ReplicatedStorage.Shared.StoreTabRules")
local SEASONS = CatPassRules.SEASONS
local RUNNING = SEASONS[#SEASONS].endsAt - 60
local OVER = SEASONS[#SEASONS].endsAt

-- the Shop's cards as ShopController sends them at `now`
local function store(now: number)
	h.UI.setStore({}, nil, StoreTabRules.passShown(LiveFlags.isOn, now), 199, 25, nil)
end

local function look(now: number)
	h.storeTabsState(false)
	for _, key in { "codes", "shopLook", "looksPacks", "shopTrim", "shopOneBar", "passTabRests" } do
		h.flag(key, true)
	end
	store(now)
end

local function check(name: string, season: boolean, open: string)
	h.UIShim.advance(0.5)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local rail
	for _, piece in gui:GetDescendants() do
		if piece.Name == "Rail" and piece:FindFirstChild("Featured") then
			rail = piece
		end
	end
	if rail == nil then
		error(`{name}: no bar of tabs in the Shop`)
	end
	if (rail:FindFirstChild("CatPass") ~= nil) ~= season then
		error(`{name}: the CatPass tab {if season then "is missing" else "shows with no season"}`)
	end
	local tabs = {}
	for _, tab in rail:GetChildren() do
		if tab:IsA("TextButton") then
			table.insert(tabs, tab)
			if
				tab:GetAttribute("Picked") ~= nil
				and tab:GetAttribute("Picked") ~= (tab.Name == open)
			then
				error(`{name}: the {tab.Name} tab is lit wrongly, {open} is the open one`)
			end
		end
	end
	table.sort(tabs, function(a, b)
		return a.AbsolutePosition.Y < b.AbsolutePosition.Y
	end)
	local step = nil
	for index = 2, #tabs do
		local far = tabs[index].AbsolutePosition.Y - tabs[index - 1].AbsolutePosition.Y
		step = step or far
		if math.abs(far - step) > 1.5 then
			error(`{name}: a gap in the bar before the {tabs[index].Name} tab`)
		end
	end
	local at = rail.Parent
	while at:FindFirstChild("Cards") == nil do
		at = at.Parent
	end
	local filled = false
	for _, piece in at.Cards:GetDescendants() do
		filled = filled or piece:IsA("GuiButton")
	end
	if not filled then
		error(`{name}: the {open} page is empty`)
	end
end

local function scene(name: string, tab: string)
	return {
		name,
		function()
			look(OVER)
			h.UI.open("Shop")
			h.UI.showShopTab(tab)
			check(name, false, if tab == "CatPass" then "Featured" else tab)
		end,
	}
end

return {
	scenes = {
		scene("PassTabRestsFeatured", "Featured"),
		scene("PassTabRestsPasses", "Passes"),
		scene("PassTabRestsAsked", "CatPass"),
		{
			"PassTabRestsEnded",
			function()
				look(RUNNING)
				h.UI.open("Shop")
				h.UI.showShopTab("CatPass")
				check("PassTabRestsEnded", true, "CatPass")
				store(OVER)
				check("PassTabRestsEnded", false, "Featured")
			end,
		},
		{
			"PassTabRestsSeason",
			function()
				look(RUNNING)
				h.UI.open("Shop")
				check("PassTabRestsSeason", true, "Featured")
			end,
		},
	},
}
