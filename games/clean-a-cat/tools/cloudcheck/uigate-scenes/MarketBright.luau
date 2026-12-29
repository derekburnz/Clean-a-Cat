--!nocheck
-- marketBright (issue 5204; Derek 2026-12-29: "change the coloring of market menu so its better contrast also instead
-- of all light coloring"): the Market's cards in strong colours. Fails when a card has no strong face, when a word
-- straight on it is not white with an outline, or when a crate, a pet and a kit share one colour. MarketBright: the
-- cards the game shows. MarketBrightStock: the bigger ones with the chances on them (stallTrim off).
local h = ...

local ODDS = { { pet = "Clover", rarity = "Common", name = "Clover", chance = "100%" } }

local function sold(slot, name, price, more)
	local t = {
		slot = slot,
		name = name,
		say = name,
		priceText = tostring(price),
		afford = price <= 4000,
		done = false,
		left = 2,
		short = "Every supply",
		does = "A bit of every supply",
		extra = "10 Shampoo, 10 Soap",
	}
	for key, value in more do
		t[key] = value
	end
	return t
end

local TILES = {
	sold("s1", "Bubble Crate", 3000, { icon = "CrateBubble", crate = "normal", odds = ODDS }),
	sold("s2", "Spa Kit", 1500, { icon = "SupplyRibbon", off = "19% off!" }),
	sold("s3", "Angler", 12000, { pet = "Angler", rarity = "Rare" }),
	sold("s4", "Decor Crate", 2500, {
		icon = "Crate",
		odds = ODDS,
		pool = { { icon = "ShopBuildFishTank", text = "100%", say = "Fish Tank 100%" } },
	}),
	sold("s5", "Ember", 12000, { pet = "Ember", rarity = "Epic" }),
	sold("s6", "Fish Tank", 3000, { icon = "ShopBuildFishTank", done = true, left = 0 }),
}

local function white(c): boolean
	return math.min(c.R, c.G, c.B) > 0.9
end

local function straight(parent, out)
	for _, child in parent:GetChildren() do
		if child:IsA("TextLabel") then
			table.insert(out, child)
		elseif child:IsA("Frame") and child.BackgroundTransparency >= 1 then
			straight(child, out)
		end
	end
	return out
end

local function check(trim)
	for _, key in
		{
			"marketBright",
			"townStall",
			"stallStock",
			"coinBand",
			"phoneFill",
			"windowFit",
			"edgeRoom",
			"textSizeFit",
			"marketRoom",
		}
	do
		h.flag(key, true)
	end
	h.hud(true)
	h.UI.setCoins(4000)
	h.UI.setStall({ next = "New stock 4:05", grid = true, trim = trim, tiles = TILES })
	h.UI.closeAll()
	h.UI.open("Stall")
	h.UIShim.advance(0.5)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local feet = {}
	for i = 1, 6 do
		local card = gui.HUD.Root.Stall:FindFirstChild(`Slot_s{i}`, true)
		local face = card and card:FindFirstChild("BrightFace")
		if face == nil then
			error(`marketBright: card s{i} is pale`)
		end
		local keys = face.Color.Keypoints
		local foot = keys[#keys].Value
		feet[i] = string.format("%.2f,%.2f,%.2f", foot.R, foot.G, foot.B)
		for _, label in straight(card, {}) do
			if
				label.Text ~= ""
				and not (white(label.TextColor3) and label:FindFirstChildOfClass("UIStroke"))
			then
				error(`marketBright: "{label.Text}" on card s{i} is not white with an outline`)
			end
		end
	end
	if feet[1] == feet[2] or feet[2] == feet[3] or feet[1] == feet[3] then
		error("marketBright: a crate, a kit and a pet share a colour")
	end
end

return {
	scenes = {
		{
			"MarketBright",
			function()
				check(true)
			end,
		},
		{
			"MarketBrightStock",
			function()
				check(false)
			end,
		},
	},
}
