--!nocheck
-- PassRoom (issue 4476, switch passRoom): the Christmas Pass with every window switch live has, on a laptop taller than
-- the room between the screen's edges: its track was cut, so the Paid row lost its lower half, and its foot ran past the
-- screen. PassRoomPaid fails while a row's end is under the track's edge or the card passes the screen. PassRoomWear is
-- the outfits page, whose tiles stood 25 to 35 px below the words Pets and Spa on a tablet, a PC and a TV.
local h = ...

local christmas = false -- the Christmas look is on for a scene here

local SWITCHES = {
	"catPass",
	"catPassPaid",
	"catPassInfo",
	"christmasEvent",
	"passLayout",
	"passBanner",
	"passSteady",
	"passKeep",
	"shortMenuFit",
	"textSizeFit",
	"passRoom",
}

local function open(points, wear)
	local Window = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Window")
	for key, flag in Window do
		if type(flag) == "string" and string.match(key, "_FLAG$") then
			h.flag(flag, true)
		end
	end
	for _, key in SWITCHES do
		h.flag(key, true)
	end
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_passNoWear", false) -- (issue 5342) it takes this page away
	h.flag("passWear", wear ~= nil)
	h.UI.setPassWear(wear)
	christmas = true
	workspace:SetAttribute("ChristmasOn", true)
	h.UI.setCatPass({
		season = 1,
		daysLeft = 23,
		points = points,
		level = points // 100,
		inLevel = points % 100,
		free = { ["1"] = true },
		paid = { ["1"] = true, ["2"] = true },
		owned = true,
		paidOn = true,
	}, nil, true)
	h.UI.open("CatPass")
	h.UIShim.advance(1)
	for _, item in game:GetService("Players").LocalPlayer.PlayerGui:GetDescendants() do
		if item.Name == "CatPass" and item:FindFirstChild("Holder") then
			return item -- the window's layer, not the HUD's button of the same name
		end
	end
	error("PassRoom: the window did not open")
end

local function foot(piece)
	return piece.AbsolutePosition.Y + piece.AbsoluteSize.Y
end

local function whole(scene, layer)
	local card = layer:FindFirstChild("Card", true)
	local inset = game:GetService("GuiService"):GetGuiInset().Y
	local bottom = workspace.CurrentCamera.ViewportSize.Y - inset
	if foot(card) > bottom + 0.5 then
		error(
			string.format("%s: the window runs %.0f px past the screen", scene, foot(card) - bottom)
		)
	end
	local track, paid = layer:FindFirstChild("Track", true), layer:FindFirstChild("PaidLabel", true)
	if foot(paid) > foot(track) + 0.5 then
		error(string.format("%s: the lower row loses %.0f px", scene, foot(paid) - foot(track)))
	end
end

return {
	close = function()
		if christmas then
			christmas = false
			workspace:SetAttribute("ChristmasOn", nil)
			h.UI.setPassWear(nil)
		end
	end,
	scenes = {
		{
			"PassRoomPaid",
			function()
				whole("PassRoomPaid", open(1270, nil))
			end,
		},
		{
			"PassRoomWear",
			function()
				local layer = open(
					1050,
					{ owned = { outfit = { "BowTie" }, theme = {} }, wear = { outfit = "BowTie" } }
				)
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.CatPassWindow")
					.showWear(true)
				h.UIShim.advance(0.5)
				whole("PassRoomWear", layer)
				local column = layer:FindFirstChild("Wear1", true)
				for label, tile in { FreeLabel = "Free", PaidLabel = "Paid" } do
					local off = column:FindFirstChild(tile).AbsolutePosition.Y
						- layer:FindFirstChild(label, true).AbsolutePosition.Y
					if math.abs(off) > 4 then
						error(
							string.format(
								"PassRoomWear: %s's tiles stand %.0f px off their label",
								label,
								off
							)
						)
					end
				end
			end,
		},
	},
}
