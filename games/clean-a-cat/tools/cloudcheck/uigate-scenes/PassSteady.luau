--!nocheck
-- PassSteady (issue 3762, switch passSteady; Derek 2026-12-21: the CatPass "shakes a little and stuff loading in" opened
-- from the Shop's CatPass tab): with the Christmas look on, the Shop's CatPass tab is shown and the CatPass opened
-- from it, as "Open the CatPass" does. The scene fails (a script error) when any piece is made in the CatPass window
-- after the frame it opens in (before the fix the open's pop drew the whole window again on 9 of its frames, about
-- 76 pieces each, its pictures new every time), when the Next big reward box or the page button shows a different
-- picture instance than on the first frame, or when any shown words read Roblox's default "Label".
-- Reward columns out of the track's view do not count (issue 5052): the session's first open on a tablet fills them a few
-- a frame after it (keepFill, on purpose), which the scene met only when no scene before it had opened the CatPass.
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

-- whether `piece` sits in a reward column wholly outside the part of the track on screen
local function outOfView(piece)
	local column = piece
	while column and column.Parent and column.Parent.Name ~= "Track" do
		column = column.Parent
	end
	local track = column and column.Parent
	if track == nil then
		return false
	end
	local left = column.AbsolutePosition.X - track.AbsolutePosition.X
	return left >= track.AbsoluteSize.X or left + column.AbsoluteSize.X <= 0
end

-- a banner that does not show is hidden by its parent and was never written on
local function onScreen(piece, layer)
	while piece ~= layer do
		if piece:IsA("GuiObject") and not piece.Visible then
			return false
		end
		piece = piece.Parent
	end
	return true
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
				h.UI.setPassWear({
					owned = { outfit = { "BowTie" }, theme = {} },
					wear = { outfit = "BowTie" },
				})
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
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.ShopWindow")
					.showTab("CatPass")
				h.UIShim.advance(2)
				local layer = windowLayer()
				if layer == nil then
					return
				end
				h.UI.open("CatPass")
				h.UIShim.advance(1 / 30) -- the open's own frame: its draw and the track's first fill
				local big, page = iconIn(layer, "NextBig"), iconIn(layer, "WearTab")
				local made = 0
				local added = {}
				local connection = layer.DescendantAdded:Connect(function(piece)
					if piece:IsA("GuiObject") then
						table.insert(added, piece)
					end
				end)
				for _ = 1, 40 do
					h.UIShim.advance(1 / 30)
					-- at the frame's end: a new column has its place, and a piece made and gone in one frame never showed
					for _, piece in added do
						if piece:IsDescendantOf(layer) and not outOfView(piece) then
							made += 1
						end
					end
					table.clear(added)
				end
				connection:Disconnect()
				if made > 0 then
					error(
						`PassSteady: {made} pieces in view were made in the CatPass after the frame it opened in`
					)
				end
				if big ~= iconIn(layer, "NextBig") or page ~= iconIn(layer, "WearTab") then
					error(
						"PassSteady: the Next big reward or page button picture was drawn again after the open"
					)
				end
				for _, piece in layer:GetDescendants() do
					if
						piece:IsA("TextLabel")
						and piece.Text == "Label"
						and onScreen(piece, layer)
					then
						error(`PassSteady: {piece:GetFullName()} reads Roblox's default "Label"`)
					end
				end
			end,
		},
	},
}
