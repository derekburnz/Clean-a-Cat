--!nocheck
-- ClaimAllOne (issue 5173, switch claimAllOne; Derek 2026-12-29: "have an open all button even if there is only 1 reward
-- to claim"). Each window with exactly one thing waiting: Claim all (Open all in Crates) shows, whole on the screen.
-- ClaimAllOneNone: a CatPass with nothing waiting has no Claim all.
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local player = game:GetService("Players").LocalPlayer

local function shown(inst)
	local node = inst
	while node and not node:IsA("PlayerGui") do
		if
			(node:IsA("GuiObject") and not node.Visible)
			or (node:IsA("LayerCollector") and not node.Enabled)
		then
			return false
		end
		node = node.Parent
	end
	return true
end

-- the button on the screen whose own words, or a label in it, start with `words`
local function button(words)
	for _, d in player.PlayerGui:GetDescendants() do
		if d:IsA("TextButton") and shown(d) then
			local texts = { d }
			for _, inner in d:GetDescendants() do
				if inner:IsA("TextLabel") and shown(inner) then
					table.insert(texts, inner)
				end
			end
			for _, one in texts do
				if string.sub(one.Text, 1, #words) == words then
					return d
				end
			end
		end
	end
	return nil
end

local function want(scene, words)
	h.UIShim.advance(3)
	local found = button(words)
	if found == nil then
		error(`{scene}: no "{words}" with one waiting`)
	end
	local node = found.Parent
	while node and not node:IsA("ScreenGui") do
		if node:IsA("GuiObject") and node.ClipsDescendants then
			local a, b = found.AbsolutePosition, found.AbsolutePosition + found.AbsoluteSize
			local c, d = node.AbsolutePosition, node.AbsolutePosition + node.AbsoluteSize
			if a.X < c.X - 1 or a.Y < c.Y - 1 or b.X > d.X + 1 or b.Y > d.Y + 1 then
				error(`{scene}: "{words}" is cut by {node.Name}`)
			end
		end
		node = node.Parent
	end
end

local function flags(list)
	h.UI.closeAll()
	h.flag("claimAll", true)
	h.flag("claimAllOne", true)
	for _, key in list do
		h.flag(key, true)
	end
end

local function pass(claimed)
	flags({ "catPass", "catPassPaid", "passLayout", "passKeep", "shortMenuFit" })
	h.UI.setCatPass({
		season = 1,
		daysLeft = 23,
		points = 240,
		level = 2,
		inLevel = 40,
		free = { ["1"] = true, ["2"] = claimed or nil },
		paid = {},
		owned = false,
		paidOn = true,
	}, 199, true)
	h.UI.open("CatPass")
end

return {
	scenes = {
		{
			"ClaimAllOneGifts",
			function()
				flags({ "windowFit", "giftBoard", "giftsTomorrow", "giftTop", "playGiftSteps" })
				h.allButtons(true)
				local ladder = h.UIShim.require(CLIENT .. "UI.PlayGiftLadder")
				ladder.setShown(true)
				ladder.set(310, 1)
				h.UI.open("PlayGifts")
				want("ClaimAllOneGifts", "Claim all")
			end,
		},
		{
			"ClaimAllOnePass",
			function()
				pass(false)
				want("ClaimAllOnePass", "Claim all")
			end,
		},
		{
			"ClaimAllOneNone",
			function()
				pass(true)
				h.UIShim.advance(3)
				if button("Claim all") then
					error("ClaimAllOneNone: Claim all shows with nothing waiting")
				end
			end,
		},
		{
			"ClaimAllOneIndex",
			function()
				flags({
					"catIndexWindow",
					"indexTabs",
					"indexOneList",
					"indexMilestones",
					"indexNext",
					"claimAllMiddle",
					"claimAllTop",
				})
				h.hud(true)
				local entries = h.indexMilestoneEntries(30)
				local rows = h.indexMilestoneRows(entries, {})
				for index, row in rows do
					row.reached = index == 1
					row.claimed = false
				end
				h.UI.setIndex(entries, { Muffin = true }, 2)
				h.UI.setIndexMilestones(rows, {})
				h.UI.open("CatIndex")
				h.UI.showIndexTab("Cats", nil, nil)
				want("ClaimAllOneIndex", "Claim all")
			end,
		},
		{
			"ClaimAllOneHotel",
			function()
				flags({ "catHotel", "hotelBig", "crateTypes", "hotelRooms" })
				game:GetService("ReplicatedStorage"):SetAttribute("SpaBig", true)
				h.UIShim.require(CLIENT .. "UI.HotelRooms").showOdds(false)
				local t = os.time()
				h.UI.setHotel({
					open = true,
					rooms = 3,
					stays = {
						["1"] = {
							kind = "Marble",
							rarity = "Rare",
							hours = 1,
							minutes = 60,
							endsAt = t - 10,
						},
						["2"] = {
							kind = "Cotton",
							rarity = "Common",
							hours = 0.5,
							minutes = 30,
							endsAt = t + 720,
						},
					},
					guest = { kind = "LilacCloud", rarity = "Epic" },
					now = t,
				}, 0)
				h.UI.open("Hotel")
				want("ClaimAllOneHotel", "Claim all")
			end,
		},
		{
			"ClaimAllOneCrate",
			function()
				flags({
					"pets",
					"crateWindow",
					"crateMenu",
					"crateShelf",
					"crateTypes",
					"crateKinds",
					"cratePics",
					"crateOpenAll",
				})
				local Shelf = h.UIShim.require(CLIENT .. "Controllers.CrateShelfController")
				local CrateRules = h.UIShim.require("ReplicatedStorage.Shared.CrateRules")
				for _, kind in CrateRules.KINDS do
					player:SetAttribute(
						CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind,
						if kind == "normal" then 1 else 0
					)
				end
				Shelf.setPets({ { id = 1, kind = "Clover", star = 1 } })
				Shelf.show()
				want("ClaimAllOneCrate", "Open all")
			end,
		},
	},
	close = function()
		local CrateRules = h.UIShim.require("ReplicatedStorage.Shared.CrateRules")
		for _, kind in CrateRules.KINDS do
			player:SetAttribute(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind, nil)
		end
		h.UI.setCatPass(nil, nil, false)
		h.UI.closeAll()
	end,
}
