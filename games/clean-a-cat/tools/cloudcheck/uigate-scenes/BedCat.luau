--!nocheck
-- BedCat (issue 5185, switch bedCat): the Index's cat popout with what the cat gives on the spa's bed. BedCatPut: a
-- washed cat's bonus and its "Put on bed". BedCatHere: the cat on the bed, with "Bring Suds back". BedCatNotYet: a "?"
-- cat shows its bonus and no button. BedCatLongest: the longest words, with both stamps. BedCatEarly: before the Main
-- Quests are done nothing of it shows.
local h = ...
local player = game:GetService("Players").LocalPlayer

local function row()
	local pop = player:WaitForChild("PlayerGui"):FindFirstChild("IndexPop", true)
	return pop and pop:FindFirstChild("BedCat", true)
end

local function open(entries, chip, cat, bed, early)
	h.hud(true)
	h.UI.setCoins(999999)
	for _, flag in
		{
			"catIndexWindow",
			"indexTabs",
			"indexOneList",
			"indexLegend",
			"indexQuick",
			"moreCats",
			"newCoats",
			"catVariants",
			"specialVisitors",
			"bonusPics",
			"guideQuest",
			"bedCat",
		}
	do
		h.flag(flag, true)
	end
	local Guide = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	player:SetAttribute("GuideAt", Guide.TEN_BASE + (if early then 3 else #Guide.TEN + 1))
	player:SetAttribute("BedCat", bed)
	h.UI.setIndex(entries, {}, 2)
	h.UI.open("CatIndex")
	h.UI.showIndexTab("Cats", chip, cat)
end

-- The row says `line` and shows only the button `button` (nil for none).
local function want(line, button)
	local box = row()
	if box == nil or not box.Visible then
		error("BedCat: the row is not shown")
	end
	if box.Bonus.Text ~= line then
		error(`BedCat: the row says "{box.Bonus.Text}", wanted "{line}"`)
	end
	for _, name in { "PutOnBed", "SudsBack" } do
		if box[name].Visible ~= (name == button) then
			error(`BedCat: {name} should be {if name == button then "shown" else "hidden"}`)
		end
	end
	return box
end

return {
	scenes = {
		{
			"BedCatPut",
			function()
				open(h.indexEntries(), nil, "Cotton", nil)
				want("+2% tips on your bed", "PutOnBed")
			end,
		},
		{
			"BedCatHere",
			function()
				open(h.indexEntries(), nil, "LilacCloud", "LilacCloud")
				want("On your bed: +6% tips", "SudsBack")
			end,
		},
		{
			"BedCatNotYet",
			function()
				open({}, "Legendary", "Starcoat", nil)
				want("+8% tips on your bed", nil)
			end,
		},
		{
			"BedCatLongest",
			function()
				-- the fifth special cat gives faster helpers, the longest words
				local entries = { Prism = { washed = true, resident = true } }
				open(entries, nil, "Prism", "Prism")
				want("On your bed: +8% faster helpers", "SudsBack")
			end,
		},
		{
			"BedCatEarly",
			function()
				open(h.indexEntries(), nil, "Cotton", nil, true)
				local box = row()
				if box and box.Visible then
					error("BedCat: the row shows before the Main Quests are done")
				end
			end,
		},
	},
	close = function()
		player:SetAttribute("BedCat", nil)
		player:SetAttribute("GuideAt", nil)
	end,
}
