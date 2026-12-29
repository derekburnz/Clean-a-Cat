--!nocheck
-- hotelBright (issue 5205; Derek 2026-12-29: "make most of the menus have the proper colring contrast"): the Cat
-- Hotel's cards in strong colours. Fails when a card has no strong face, when a word straight on it is not white with
-- an outline, or when a ready, a sleeping, an empty and an unbuilt room do not each have their own colour.
-- HotelBrightOff fails when a kept card does not go back to its pale look.
local h = ...

local storage = game:GetService("ReplicatedStorage")

local function open()
	for _, key in { "catHotel", "hotelBig", "crateTypes", "hotelRooms", "hotelBright" } do
		h.flag(key, true)
	end
	storage:SetAttribute("SpaBig", true)
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HotelRooms").showOdds(false)
	local t = os.time()
	h.UI.setHotel({
		open = true,
		rooms = 3,
		stays = {
			["1"] = { kind = "Marble", rarity = "Rare", hours = 1, minutes = 60, endsAt = t - 10 },
			["2"] = {
				kind = "Cotton",
				rarity = "Common",
				hours = 0.5,
				minutes = 30,
				endsAt = t + 12 * 60,
			},
		},
		guest = { kind = "LilacCloud", rarity = "Epic" },
		now = t,
	}, 0)
	h.UI.open("Hotel")
	h.UIShim.advance(0.3)
end

local function check(bright: boolean)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local layer = gui.HUD.Root.Hotel:FindFirstChild("RoomCards", true)
	local feet, seen = {}, 0
	for _, name in { "Room1", "Room2", "Room3", "Room4", "Stay1" } do
		local card = layer:FindFirstChild(name, true)
		if card == nil then
			error(`hotelBright: no {name}`)
		end
		local face = card:FindFirstChild("BrightFace")
		if (face ~= nil) ~= bright then
			error(`hotelBright: {name} is {if bright then "pale" else "still strong"}`)
		end
		if face then
			local keys = face.Color.Keypoints
			local c = keys[#keys].Value
			local foot = string.format("%.2f,%.2f,%.2f", c.R, c.G, c.B)
			if feet[foot] then
				error(`hotelBright: {name} has the colour of {feet[foot]}`)
			end
			feet[foot] = name
		end
		for _, label in card:GetChildren() do
			if label:IsA("TextLabel") and label.Visible and label.Text ~= "" then
				seen += 1
				local c = label.TextColor3
				local white = math.min(c.R, c.G, c.B) > 0.9
				if
					white ~= bright
					or (label:FindFirstChildOfClass("UIStroke") ~= nil) ~= bright
				then
					error(
						`hotelBright: "{label.Text}" on {name} is wrong for {if bright
							then "a strong"
							else "a pale"} card`
					)
				end
			end
		end
	end
	if seen < 5 then
		error(`hotelBright: {seen} words`)
	end
end

return {
	scenes = {
		{
			"HotelBright",
			function()
				open()
				check(true)
			end,
		},
		{
			"HotelBrightOff",
			function()
				open()
				local gui = game:GetService("Players").LocalPlayer
					:FindFirstChildOfClass("PlayerGui")
				local cards = gui.HUD.Root.Hotel:FindFirstChild("RoomCards", true)
				local rims = {}
				for _, card in cards:GetDescendants() do
					if card:FindFirstChild("BrightFace") then
						rims[card] = card:FindFirstChildOfClass("UIStroke").Color:ToHex()
					end
				end
				assert(next(rims), "hotelBright: no strong card to take back")
				storage:SetAttribute("LiveFlag_hotelBright", false)
				h.UI.closeAll()
				h.UI.open("Hotel")
				h.UIShim.advance(0.3)
				check(false)
				for card, rim in rims do
					local edge = card.Parent and card:FindFirstChildOfClass("UIStroke")
					if edge and edge.Color:ToHex() == rim then
						error(`hotelBright: {card.Name} keeps its strong rim`)
					end
				end
				storage:SetAttribute(
					"LiveFlag_hotelBright",
					storage:GetAttribute("UIGatePin_hotelBright") == true
				)
			end,
		},
	},
}
