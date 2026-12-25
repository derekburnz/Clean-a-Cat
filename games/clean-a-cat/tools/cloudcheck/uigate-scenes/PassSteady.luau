--!nocheck
-- PassSteady (issue 3762, switch passSteady; Derek 2026-12-21: the CatPass "shakes a little and stuff loading in" opened
-- from the Shop's CatPass tab): with the Christmas look on, the Shop's CatPass tab is shown and the CatPass opened
-- from it, as "Open the CatPass" does. The scene fails (a script error) when any piece is made in the CatPass window
-- after the frame it opens in (before the fix the open's pop drew the whole window again on 9 of its frames, about
-- 76 pieces each, its pictures new every time), when the Next big reward box or the page button shows a different
-- picture instance than on the first frame, or when any shown words read Roblox's default "Label".
local h = ...

local function gui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local function windowLayer()
	for _, piece in gui():GetDescendants() do
		if piece.Name == "CatPass" and piece:FindFirstChild("Holder") then
			return piece
		end
	end
	return nil
end

local function iconIn(layer, name)
	local box = layer:FindFirstChild(name, true)
	return if box then box:FindFirstChild("Icon", true) else nil
end

return {
	scenes = {
		{
			"PassSteady",
			function()
				h.flag("catPass", true)
				h.flag("catPassPaid", true)
				h.flag("christmasEvent", true)
				h.flag("passSteady", true)
				h.flag("passBanner", true) -- as on dev: the plain Buy button runs onto the page button at Roblox's largest text
				workspace:SetAttribute("ChristmasOn", true)
				-- the page button shows where passWear is on (dev's state); elsewhere its tap size is passWear's own matter
				h.UI.setPassWear({ owned = { outfit = { "BowTie" }, theme = {} }, wear = { outfit = "BowTie" } })
				h.UI.setCatPass({
					season = 1,
					daysLeft = 17,
					points = 328,
					level = 3,
					inLevel = 28,
					free = { ["1"] = true, ["2"] = true, ["3"] = true },
					paid = {},
					owned = false,
					paidOn = true,
				}, 199, true)
				h.UI.setStore({}, nil, true, 199, 25, nil)
				h.UIShim.advance(3)
				h.UI.open("Shop")
				h.UIShim.advance(2)
				h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.ShopWindow").showTab("CatPass")
				h.UIShim.advance(2)
				local layer = windowLayer()
				if layer == nil then
					return
				end
				h.UI.open("CatPass")
				h.UIShim.advance(1 / 30) -- the open's own frame: its draw and the track's first fill
				local big, page = iconIn(layer, "NextBig"), iconIn(layer, "WearTab")
				local made = 0
				local connection = layer.DescendantAdded:Connect(function(piece)
					if piece:IsA("GuiObject") then
						made += 1
					end
				end)
				for _ = 1, 40 do
					h.UIShim.advance(1 / 30)
				end
				connection:Disconnect()
				if made > 0 then
					error(`PassSteady: {made} pieces were made in the CatPass after the frame it opened in`)
				end
				if big ~= iconIn(layer, "NextBig") or page ~= iconIn(layer, "WearTab") then
					error("PassSteady: the Next big reward or page button picture was drawn again after the open")
				end
				for _, piece in layer:GetDescendants() do
					if piece:IsA("TextLabel") and piece.Visible and piece.Text == "Label" then
						error(`PassSteady: {piece:GetFullName()} reads Roblox's default "Label"`)
					end
				end
			end,
		},
	},
}
