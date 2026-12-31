--!nocheck
-- TinyPhone (issue 4438, switch tinyPhone): words on the smallest phone, seen by eye. Daily: a day's line inside its
-- card ("2 pets inside" ran over both edges). Index: every rarity name whole in its button ("Uncommon" lost its last
-- letter). Pets: Fuse clear of the pet's last line. Each fails with the switch off on a small phone.
local h = ...

local function on(keys)
	h.flag("tinyPhone", true)
	h.flag("textSizeFit", true)
	h.flag("bigTextMenus", true) -- words that outgrow their box with the largest text (phonecomfort) are its part
	for _, key in keys do
		h.flag(key, true)
	end
end

local function gui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

return {
	scenes = {
		{
			"TinyPhoneDaily",
			function()
				on({
					"checkinCard",
					"checkinShow",
					"checkinBest",
					"checkinToday",
					"checkinNoSkip",
					"checkinBig",
				})
				-- (dailyCards, issue 4749) the cards before it: dev has that switch on
				game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_dailyCards", false)
				h.UI.setCheckin(6, 5, true)
				h.UI.open("Checkin")
				h.UIShim.advance(0.6)
				local days = gui():FindFirstChild("Days", true)
				for day = 1, 7 do
					local card = days[`Day{day}`]
					local does = card:FindFirstChild("Does", true)
					local spare = (card.AbsoluteSize.X - does.TextBounds.X) / 2
					if spare < 2 then
						error(
							`TinyPhone: day {day}'s "{does.Text}" has {spare} px beside it in its card`,
							0
						)
					end
				end
			end,
		},
		{
			"TinyPhoneIndex",
			function()
				on({
					"catIndexWindow",
					"indexTabs",
					"indexOneList",
					"indexLegend",
					"legendPolish",
					"indexQuick",
					"indexMilestones",
					"indexNext",
					"indexSpecial",
					"moreCats",
					"claimAllTop",
					"indexNoGoals",
					"indexPlainBar",
				})
				local entries = h.indexMilestoneEntries(5)
				local rows = h.indexMilestoneRows(entries, {})
				for _, row in rows do
					row.reached, row.claimed = false, false
					row.have = math.min(row.have, row.need - 1)
				end
				h.UI.setIndex(entries, {}, 2)
				h.UI.setIndexMilestones(rows, {})
				h.UI.open("CatIndex")
				h.UI.showIndexTab("Cats", nil, nil)
				h.UIShim.advance(0.6)
				local seen = 0
				for _, pill in gui():FindFirstChild("Legend", true):GetChildren() do
					local name = pill:IsA("GuiButton") and pill:FindFirstChild("Name")
					if name then
						seen += 1
						if name.TextBounds.X > name.AbsoluteSize.X + 0.5 then
							error(
								`TinyPhone: "{name.Text}" is {name.TextBounds.X} px wide in {name.AbsoluteSize.X}`,
								0
							)
						end
					end
				end
				if seen < 5 then
					error(`TinyPhone: {seen} rarity buttons in the Index`, 0)
				end
			end,
		},
		{
			"TinyPhonePets",
			function()
				on({
					"pets",
					"petsWindow",
					"petsTidy",
					"petSingles",
					"equipBest",
					"petBreakdown",
					"petOneLine",
					"petPerks",
					"bonusPics",
					"slotPics",
					"petsRead",
					"petFit",
					"fuseShow",
					"fuseSoft",
					"fuseAll",
					"petTileClear",
					"menuTidy", -- the tile's height at the largest text
					"windowRoom",
				})
				h.UI.setPets({
					{ id = 1, kind = "Clover", star = 1 },
					{ id = 2, kind = "Clover", star = 1 },
					{ id = 3, kind = "Clover", star = 1 },
					{ id = 4, kind = "King", star = 1 },
				}, {}, false)
				h.UI.setPetCrates("normal", 0)
				h.UI.open("Pets")
				h.UIShim.advance(0.6)
				local fuse = gui():FindFirstChild("Fuse", true)
				if h.UIShim.require("ReplicatedStorage.Shared.LiveFlags").isOn("fuseCalm") then
					-- (issue 5339) Fuse is in the tile's top corner: over the pet's name, not on it
					local name = fuse.Parent.Stack:FindFirstChild("Name")
					local foot = fuse.AbsolutePosition.Y + fuse.AbsoluteSize.Y
					if foot > name.AbsolutePosition.Y + 6 then
						error(`TinyPhone: Fuse ends at {foot}, on the pet's name`, 0)
					end
					return
				end
				local low = 0
				for _, line in fuse.Parent.Stack:GetChildren() do
					if line:IsA("TextLabel") and line.Visible then
						low = math.max(low, line.AbsolutePosition.Y + line.AbsoluteSize.Y)
					end
				end
				local gap = fuse.AbsolutePosition.Y - low
				if gap < 4 then
					error(`TinyPhone: Fuse stands {gap} px under the pet's last line`, 0)
				end
			end,
		},
	},
	close = function()
		h.UI.closeAll()
	end,
}
