--!nocheck
-- IndexLegendPolish (issue 3513, switch legendPolish): the Index's legend as white pills (strip, name, bar, count) and
-- the list's themed scroll track. The Cats tab with dev's long roster and a step to claim (the "!" beside a name);
-- the list jumped to its Rare block (the Rare pill marked; the jump itself lands a frame later); and the Pets tab during Winter
-- Bells (an Event pill first). Each fails when a pill has no bar or count, when the marked pill is not the one in
-- view, or when the track or its thumb is missing, or the list's own bar still shows beside it.
local h = ...

local function base()
	h.hud(true)
	h.UI.setCoins(999999)
	h.flag("catIndexWindow", true)
	h.flag("indexTabs", true)
	h.flag("indexOneList", true)
	h.flag("indexLegend", true)
	h.flag("indexQuick", true)
	h.flag("legendPolish", true)
	h.flag("indexPlainBar", false) -- (issue 4003) the pink track gives way to the list's own bar with it on
	h.flag("moreCats", true)
	h.flag("newCoats", true)
	h.flag("catVariants", true)
	h.flag("specialVisitors", true)
end

local function gui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

-- `least` pills or more, each with its strip and count; `marked` (a block key) wears the pale pink fill
local function wantPills(least, marked)
	local legend = gui():FindFirstChild("Legend", true)
	if legend == nil or not legend.Visible then
		error("IndexLegendPolish: the legend is not shown")
	end
	local count = 0
	local white = Color3.new(1, 1, 1)
	for _, child in legend:GetChildren() do
		if child:IsA("TextButton") then
			count += 1
			if child:FindFirstChild("Strip") == nil or child:FindFirstChild("Count") == nil then
				error(`IndexLegendPolish: {child.Name} is not a polished pill (no strip or count)`)
			end
			local on = child.BackgroundColor3 ~= white
			if child:FindFirstChild("BrightFace") then -- (indexBright) every pill has a colour: the marked one's ring is thick
				on = child:FindFirstChildOfClass("UIStroke").Thickness > 3
			end
			if marked and (child.Name == `Jump{marked}`) ~= on then
				error(`IndexLegendPolish: {child.Name} marked {on}, the block in view is {marked}`)
			end
		end
	end
	if count < least then
		error(`IndexLegendPolish: {count} pills, wanted {least} or more`)
	end
end

local function wantTrack(thumb)
	if game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_indexPlainBar") == true then
		return -- (issue 4003) dev's switch state: the list's own bar, checked by IndexNoGoals
	end
	local track = gui():FindFirstChild("ScrollTrack", true)
	if track == nil or not track.Visible then
		error("IndexLegendPolish: the themed scroll track is not shown")
	end
	if track.Thumb.Visible ~= thumb then
		error(`IndexLegendPolish: the thumb should be {if thumb then "shown" else "hidden"}`)
	end
	local cards = gui():FindFirstChild("Cards", true)
	if cards and cards.ScrollBarThickness ~= 0 then
		error("IndexLegendPolish: the list's own scroll bar still shows beside the track")
	end
end

return {
	scenes = {
		{
			"IndexPolishCats",
			function()
				base()
				h.flag("indexMilestones", true)
				h.flag("indexNext", true)
				h.flag("indexClaimSeen", true)
				local entries = h.indexMilestoneEntries(30)
				h.UI.setIndex(entries, { Muffin = true }, 2)
				h.UI.setIndexMilestones(h.indexMilestoneRows(entries, {}), {})
				h.UI.open("CatIndex")
				h.UI.showIndexTab("Cats", nil, nil)
				wantPills(5, "Common")
				wantTrack(true)
			end,
		},
		{
			"IndexPolishJumpRare",
			function()
				base()
				h.UI.setIndex(h.indexEntries(), {}, 2)
				h.UI.open("CatIndex")
				h.UI.showIndexTab("Cats", "Rare", nil)
				wantPills(5, "Rare")
				wantTrack(true)
			end,
		},
		{
			"IndexPolishPets",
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
				h.UI.showIndexTab("Pets", nil, nil)
				wantPills(3, nil)
			end,
		},
	},
	close = function()
		workspace:SetAttribute("ChristmasOn", nil)
	end,
}
