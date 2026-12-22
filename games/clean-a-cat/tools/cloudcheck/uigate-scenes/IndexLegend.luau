--!nocheck
-- IndexLegend (issue 3284, switch indexLegend): the Index's one list with the rarity legend in the side panel's
-- place and a card's popout. The Cats tab with the long roster dev has and both goals; the same list jumped to its
-- Rare block (the legend's Rare button marked); a found cat's popout and a "?" cat's (the chance line shows either
-- way); the Pets tab during Winter Bells (an Event button first) with a pet's popout; and Cosmetics with a look's.
-- IndexLegendQuickOpen is the open by itself with indexQuick (drawn at the frame's end, a block a frame).
-- Each other scene fails when its piece is missing: the legend with a button per block and no side panel, or the popout.
local h = ...

local function base()
	h.hud(true)
	h.UI.setCoins(999999)
	h.flag("catIndexWindow", true)
	h.flag("indexTabs", true)
	h.flag("indexOneList", true)
	h.flag("indexLegend", true)
	h.flag("indexQuick", true)
	h.flag("moreCats", true)
	h.flag("newCoats", true)
	h.flag("catVariants", true)
	h.flag("specialVisitors", true)
end

-- a switch as this run has it (dev's switch state keeps every switch on, whatever the scene asks)
local function isOn(name)
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

local function gui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

-- the legend shows `least` buttons or more and the side panel is gone
local function wantLegend(least)
	local legend = gui():FindFirstChild("Legend", true)
	local panel = gui():FindFirstChild("PanelHolder", true)
	if legend == nil or not legend.Visible then
		error("IndexLegend: the legend is not shown")
	end
	if panel and panel.Visible then
		error("IndexLegend: the side panel still shows beside the legend")
	end
	local count = 0
	for _, child in legend:GetChildren() do
		if child:IsA("TextButton") then
			count += 1
		end
	end
	if count < least then
		error(`IndexLegend: {count} legend buttons, wanted {least} or more`)
	end
end

local function wantPop(open)
	local pop = gui():FindFirstChild("IndexPop", true)
	if pop == nil or pop.Visible ~= open then
		error(`IndexLegend: the popout should be {if open then "open" else "closed"}`)
	end
	if open then
		local chance = pop:FindFirstChild("Chance", true)
		if chance == nil or chance.Text == "" then
			error("IndexLegend: the popout shows no chance line")
		end
	end
end

return {
	scenes = {
		{
			"IndexLegendCats",
			function()
				base()
				h.flag("indexMilestones", true)
				h.flag("indexNext", true)
				local entries = h.indexMilestoneEntries(30)
				h.UI.setIndex(entries, { Muffin = true }, 2)
				h.UI.setIndexMilestones(h.indexMilestoneRows(entries, {}), {})
				h.UI.open("CatIndex")
				h.UI.showIndexTab("Cats", nil, nil) -- (indexQuick) the open's own draw comes at the frame's end
				wantLegend(5)
				wantPop(false) -- no popout opens by itself
			end,
		},
		{
			-- (indexQuick) the open alone: one draw at the frame's end, the first block at once and the rest a block
			-- a frame; the gate checks the settled window
			"IndexLegendQuickOpen",
			function()
				base()
				h.UI.setIndex(h.indexEntries(), {}, 2)
				h.UI.open("CatIndex")
			end,
		},
		{
			-- (indexClaimSeen) one Legendary cat washed is half of the Legendary cats: with the Common cats in view,
			-- the goal beside the tabs is Legendary's with its Claim, and the Legendary legend button wears the "!"
			"IndexLegendClaimSeen",
			function()
				base()
				h.flag("indexMilestones", true)
				h.flag("indexNext", true)
				h.flag("indexClaimSeen", true)
				h.flag("indexNoGoals", false) -- (issue 4001) no box with a Claim of its own with it on
				h.flag("moreCats", false)
				h.flag("newCoats", false)
				h.flag("catVariants", false)
				local CatRules = h.UIShim.require("ReplicatedStorage.Shared.CatRules")
				local roster = CatRules.roster()
				local entries = {}
				local need = math.ceil(#roster.Legendary / 2)
				for index = 1, need do
					entries[roster.Legendary[index]] = { washed = true, resident = false }
				end
				h.UI.setIndex(entries, {}, 2)
				h.UI.setIndexMilestones(h.indexMilestoneRows(entries, {}), {})
				h.UI.open("CatIndex")
				h.UI.showIndexTab("Cats", nil, nil)
				wantLegend(5)
				local goals = gui():FindFirstChild("Goals", true)
				if isOn("indexNoGoals") then
					-- (issue 4001) dev's switch state: Claim all at the row's end in the boxes' place
					if gui():FindFirstChild("ClaimAllTop", true) == nil then
						error("IndexLegend: no Claim all for the Legendary step that is reached")
					end
				elseif goals == nil or goals:FindFirstChild("Claim", true) == nil then
					error(
						"IndexLegend: no Claim beside the tabs for the Legendary step that is reached"
					)
				end
				local jump = gui():FindFirstChild("JumpLegendary", true)
				if jump == nil or jump:FindFirstChild("Alert") == nil then
					error("IndexLegend: the Legendary legend button has no ! for its step to claim")
				end
				local common = gui():FindFirstChild("JumpCommon", true)
				if common and common:FindFirstChild("Alert") then
					error("IndexLegend: the Common legend button has a ! with nothing to claim")
				end
			end,
		},
		{
			"IndexLegendJumpRare",
			function()
				base()
				h.UI.setIndex(h.indexEntries(), {}, 2)
				h.UI.open("CatIndex")
				h.UI.showIndexTab("Cats", "Rare", nil)
				wantLegend(5)
				wantPop(false)
			end,
		},
		{
			"IndexLegendPopFound",
			function()
				base()
				local entries = h.indexEntries()
				h.UI.setIndex(entries, {}, 2)
				h.UI.open("CatIndex")
				local found = nil
				for id in entries do
					found = id
					break
				end
				h.UI.showIndexTab("Cats", nil, found)
				wantLegend(5)
				wantPop(true)
			end,
		},
		{
			"IndexLegendPopUnknown",
			function()
				base()
				h.UI.setIndex({}, {}, 2)
				h.UI.open("CatIndex")
				local CatRules = h.UIShim.require("ReplicatedStorage.Shared.CatRules")
				h.UI.showIndexTab("Cats", "Legendary", CatRules.roster().Legendary[1])
				wantPop(true)
			end,
		},
		{
			"IndexLegendPetsPop",
			function()
				base()
				h.flag("pets", true)
				workspace:SetAttribute("ChristmasOn", true)
				h.UI.setIndex(h.indexEntries(), {}, 2)
				h.UI.setPets({
					{ id = 1, kind = "Clover", star = 1 },
					{ id = 2, kind = "Angler", star = 2 },
				}, {}, false)
				h.UI.open("CatIndex")
				h.UI.showIndexTab("Pets", nil, "Clover")
				wantLegend(3)
				wantPop(true)
			end,
		},
		{
			"IndexLegendCosmeticsPop",
			function()
				base()
				h.UI.setIndex(h.indexEntries(), {}, 2)
				h.UI.setPassWear({
					owned = { outfit = { "BowTie" }, theme = { "Mint" } },
					wear = {},
				})
				h.UI.open("CatIndex")
				h.UI.showIndexTab("Cosmetics", "Spa looks", "theme:Mint")
				wantLegend(2)
				wantPop(true)
			end,
		},
	},
	close = function()
		workspace:SetAttribute("ChristmasOn", nil)
	end,
}
