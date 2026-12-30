--!nocheck
-- IndexClaimMark (issue 5014): the Index's Cats tab with a step to claim in every rarity. Fails when a red "!" in the
-- list on the right stands on a letter of its rarity's name or on its count, or when a name is wider than its room.
local h = ...

local function check(ok, why)
	if not ok then
		error(`IndexClaimMark: {why}`)
	end
end

-- the letters of a label, from its text bounds and its alignment
local function letters(label)
	local at, size, wide = label.AbsolutePosition, label.AbsoluteSize, label.TextBounds
	local x = at.X
	if label.TextXAlignment == Enum.TextXAlignment.Right then
		x += size.X - wide.X
	end
	return {
		x0 = x,
		x1 = x + wide.X,
		y0 = at.Y + (size.Y - wide.Y) / 2,
		y1 = at.Y + (size.Y + wide.Y) / 2,
	}
end

return {
	scenes = {
		{
			"IndexClaimMark",
			function()
				h.hud(true)
				h.UI.setCoins(999999)
				for _, name in
					{
						"catIndexWindow",
						"indexTabs",
						"indexOneList",
						"indexLegend",
						"indexQuick",
						"legendPolish",
						"indexMilestones",
						"indexNext",
						"indexClaimSeen",
						"moreCats",
						"newCoats",
						"catVariants",
						"specialVisitors",
						"tinyPhone",
					}
				do
					h.flag(name, true)
				end
				local entries = h.indexMilestoneEntries(1000)
				h.UI.setIndex(entries, {}, 2)
				h.UI.setIndexMilestones(h.indexMilestoneRows(entries, {}), {})
				h.UI.open("CatIndex")
				h.UI.showIndexTab("Cats", nil, nil)
				h.UIShim.advance(3)
				local legend = game:GetService("Players").LocalPlayer.PlayerGui
					:FindFirstChild("Legend", true)
				local marks = 0
				for _, pill in legend:GetChildren() do
					local dot = pill:FindFirstChild("Alert")
					if dot and pill.Visible then
						marks += 1
						local at, size = dot.AbsolutePosition, dot.AbsoluteSize
						for _, piece in { "Name", "Count" } do
							local box = letters(pill:FindFirstChild(piece))
							check(
								box.x1 <= at.X
									or box.x0 >= at.X + size.X
									or box.y1 <= at.Y
									or box.y0 >= at.Y + size.Y,
								`the "!" stands on "{pill:FindFirstChild(piece).Text}"`
							)
						end
						local name = pill:FindFirstChild("Name")
						check(
							name.TextBounds.X <= name.AbsoluteSize.X + 1,
							`"{name.Text}" is {name.TextBounds.X} px wide in a room of {name.AbsoluteSize.X}`
						)
					end
				end
				check(marks >= 5, `{marks} rarities wear a "!", wanted 5 or more`)
			end,
		},
	},
}
