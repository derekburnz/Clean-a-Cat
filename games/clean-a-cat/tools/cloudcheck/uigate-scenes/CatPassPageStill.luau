--!nocheck
-- CatPassPageStill (issue 2838): the CatPass's page button (the bow to the outfits and themes, the paw back to the
-- rewards) stays under the finger. Before, the outfits page left out the Buy and Claim all row and the row that says
-- what the pass is, so the window shrank (148 px on an iPad) and a second tap missed the button. The scene opens the
-- rewards with Buy and Claim all showing, turns to the outfits page and back, and fails (a script error) when the
-- button or the card moves more than half a pixel.
local h = ...

-- each switch's state before the scene, put back in close so later scene files start as they would without this one
local before = {}
local function turnOn(name)
	if before[name] == nil then
		before[name] = game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
			== true
	end
	h.flag(name, true)
end

local function pageButton()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == "WearTab" and piece.Visible then
			local card = piece
			while card and card.Name ~= "Card" do
				card = card.Parent
			end
			return piece.AbsolutePosition, if card then card.AbsoluteSize else nil
		end
	end
	return nil
end

return {
	scenes = {
		{
			"CatPassPageStill",
			function()
				game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_passNoWear", false) -- (issue 5342) it takes this page away
				turnOn("catPass")
				turnOn("catPassPaid")
				turnOn("passWear")
				h.UI.setPassWear({
					owned = { outfit = { "BowTie", "FlowerCrown" }, theme = { "Mint" } },
					wear = { outfit = "BowTie" },
				})
				-- level 6 with levels 2 to 6 waiting on the free row: Claim all shows, and Buy at 199 Robux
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
				h.UI.open("CatPass")
				h.UIShim.advance(1)
				local window =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.CatPassWindow")
				local seen = {}
				-- (issue 2861) the first look is the window as it opened, before any tap: on a wide screen it was drawn
				-- before its layer had a size, and the first tap widened it (iPad 57 px, iPhone 14 20 px)
				for step, page in { false, true, false } do
					if step > 1 then
						window.showWear(page)
						h.UIShim.advance(1)
					end
					local at, size = pageButton()
					if at == nil or size == nil then
						return -- this size or state has no page button
					end
					table.insert(seen, { page = page, at = at, size = size })
				end
				for _, s in seen do
					local moved = (s.at - seen[1].at).Magnitude > 0.5
					local grew = (s.size - seen[1].size).Magnitude > 0.5
					if moved or grew then
						local parts = {}
						for _, t in seen do
							table.insert(
								parts,
								string.format(
									"%s button %.1f,%.1f card %.1f x %.1f",
									if t.page then "outfits" else "rewards",
									t.at.X,
									t.at.Y,
									t.size.X,
									t.size.Y
								)
							)
						end
						error(
							"CatPassPageStill: the page button moved: " .. table.concat(parts, ", ")
						)
					end
				end
				window.showWear(false)
			end,
		},
	},
	-- the pass and wear state cleared and the switches back as they were
	close = function()
		h.UI.setPassWear(nil)
		h.UI.setCatPass(nil, nil, false)
		for name, was in before do
			h.flag(name, was)
		end
		table.clear(before)
	end,
}
