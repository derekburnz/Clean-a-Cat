--!nocheck
-- MarketKeep (issue 4288, switch marketKeep): the Market window keeps its cards between opens and redraws. Fails when
-- opening it again with nothing new builds anything, when an open does not start at the first card, when new coins, a
-- first tap on a price, a buy or new stock draws any card but the ones it changed, or when the kept window differs in
-- any piece (place, size, words, colour, picture) from one drawn whole with the switch off. MarketKeepStock is the
-- same check on the stock stall's bigger cards, with stallTrim off.
local h = ...

local ODDS = { { pet = "Clover", rarity = "Common", name = "Clover", chance = "100%" } }

local function tiles(coins)
	local function sold(slot, name, price, more)
		local t = {
			slot = slot,
			name = name,
			say = name,
			priceText = tostring(price),
			afford = coins >= price,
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
	return {
		sold("s1", "Bubble Crate", 3000, { icon = "CrateBubble", crate = "normal", odds = ODDS }),
		sold("s2", "Decor Crate", 2500, {
			icon = "Crate",
			odds = ODDS,
			pool = { { icon = "ShopBuildFishTank", text = "100%", say = "Fish Tank 100%" } },
		}),
		sold("s3", "Angler", 12000, { pet = "Angler", rarity = "Rare" }),
		sold("s4", "Spa Kit", 1500, { icon = "SupplyRibbon", off = "19% off!" }),
		sold("s5", "Lucky Kit", 1500, { icon = "SupplyBomb", off = "28% off!" }),
		sold("s6", "Fish Tank", 3000, { icon = "ShopBuildFishTank", done = true, left = 0 }),
	}
end

local function find(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	return gui.HUD.Root.Stall:FindFirstChild(name, true)
end

local function cards()
	local out = {}
	for i = 1, 6 do
		out[`s{i}`] = find(`Slot_s{i}`)
	end
	return out
end

local function rgb(c)
	return string.format("%.3f,%.3f,%.3f", c.R, c.G, c.B)
end

-- every drawn piece of the window's body as one line each, whatever order its cards were made in
local function look()
	local lines = {}
	local function walk(piece, path)
		for _, child in piece:GetChildren() do
			local here = `{path}/{child.Name}`
			if child:IsA("GuiObject") then
				local at, size = child.AbsolutePosition, child.AbsoluteSize
				local line = string.format(
					"%s %s %.0f,%.0f %.0fx%.0f z%d %s %s",
					here,
					child.ClassName,
					at.X,
					at.Y,
					size.X,
					size.Y,
					child.ZIndex,
					tostring(child.Visible),
					rgb(child.BackgroundColor3)
				)
				if child:IsA("TextLabel") or child:IsA("TextButton") then
					line ..= ` "{child.Text}" {rgb(child.TextColor3)} {child.TextSize}`
				elseif child:IsA("ImageLabel") then
					line ..= ` {child.Image}`
				end
				table.insert(lines, line)
			elseif child:IsA("UIStroke") then
				table.insert(lines, `{here} {rgb(child.Color)} {child.Thickness} {child.Enabled}`)
			end
			walk(child, here)
		end
	end
	walk(find("Next").Parent, "")
	table.sort(lines)
	return lines
end

local function same(scene, what, a, b)
	for i = 1, math.max(#a, #b) do
		if a[i] ~= b[i] then
			error(`{scene}: {what}: "{a[i] or "nothing"}" is not "{b[i] or "nothing"}"`)
		end
	end
end

local function check(scene, trim)
	for _, key in
		{
			"townStall",
			"stallStock",
			"coinBand",
			"phoneFill",
			"windowFit",
			"edgeRoom",
			"textSizeFit",
		}
	do
		h.flag(key, true) -- as on dev and live
	end
	h.flag("stallTrim", trim)
	h.flag("marketRoom", trim)
	h.flag("marketKeep", true)
	h.allButtons(true)
	h.UI.setCoins(4000)
	h.UI.setWashStage(nil)
	local function give(list, text)
		h.UI.setStall({ next = text or "New stock 4:05", grid = true, trim = trim, tiles = list })
		h.UIShim.advance(0.5)
	end
	give(tiles(4000))
	h.UI.open("Stall")
	h.UIShim.advance(1.5) -- past the pop-in

	-- exactly the cards named in `changed` were drawn again
	local before = cards()
	local function only(what, changed)
		local now = cards()
		for slot, card in now do
			local drawn = card ~= before[slot]
			local want = table.find(changed, slot) ~= nil
			if drawn ~= want then
				error(`{scene}: {what}: card {slot} was {if drawn then "" else "not "}drawn again`)
			end
		end
		before = now
	end

	-- shut and opened again with nothing new, from the foot of the list
	local first = look()
	local grid = find("Grid")
	grid.CanvasPosition = Vector2.new(0, 60)
	h.UI.closeAll()
	h.UIShim.advance(0.5)
	give(tiles(4000), "New stock 4:05")
	local made = h.UIShim.made
	h.UI.open("Stall")
	h.UIShim.advance(1.5)
	assert(h.UIShim.made == made, `{scene}: opening again built {h.UIShim.made - made} pieces`)
	assert(find("Grid").CanvasPosition.Y == 0, `{scene}: the window did not open at its first card`)
	only("opened again", {})
	same(scene, "opened again", look(), first)

	give(tiles(2600), "New stock 3:10") -- coins spent: the crate's 3,000 is out of reach now
	only("fewer coins", { "s1" })
	assert(
		find("Next"):FindFirstChild("Words").Text == "New stock 3:10",
		`{scene}: the countdown stood still`
	)

	local price = before.s4:FindFirstChild("Price", true)
	h.UIShim.fire(h.UIShim.eventOf(price, "Activated"))
	h.UIShim.advance(0.5)
	only("a first tap", { "s4" })
	assert(before.s4:FindFirstChild("Sure", true), `{scene}: a first tap shows no sure button`)
	h.UIShim.advance(5)
	only("the tap forgotten", { "s4" })
	assert(before.s4:FindFirstChild("Price", true), `{scene}: the price did not come back`)

	local bought = tiles(2600)
	bought[5].left = 1
	bought[3], bought[4] = bought[4], bought[3]
	give(bought)
	only("one bought and two changed places", { "s5" })

	local kept = look()
	h.flag("marketKeep", false)
	give(bought)
	h.UIShim.advance(1)
	same(scene, "kept and drawn whole", kept, look())
	h.flag("marketKeep", true)
	give(bought)
	h.UIShim.advance(1)
end

return {
	scenes = {
		{
			"MarketKeep",
			function()
				check("MarketKeep", true)
			end,
		},
		{
			"MarketKeepStock",
			function()
				check("MarketKeepStock", false)
			end,
		},
	},
}
