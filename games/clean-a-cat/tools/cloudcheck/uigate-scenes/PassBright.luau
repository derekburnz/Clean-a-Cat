--!nocheck
-- PassBright (issue 5182, switch passBright): the CatPass window in strong colours. Each scene fails when a "%" stands on
-- a card, when a piece of a card runs out of it (the "%" stood half over the next card), when a card is still pale, or
-- when the locked Paid row has no Unlock button with the price, whole and clear of the cards. An owner sees no Unlock.
-- PassBrightPress presses it: one ask to buy. PassBrightEnd looks at the last levels.
local h = ...

local passed = false -- a scene here gave the pass a state
local worn = false -- a scene here gave the pass something to wear
local listening = false
local bought = 0

local function pass(level, owned)
	return {
		season = 1,
		daysLeft = 8,
		points = level * 100 + 40,
		level = level,
		inLevel = 40,
		free = { ["1"] = level > 0 or nil, ["3"] = level > 2 or nil },
		paid = { ["1"] = owned or nil },
		owned = owned,
		paidOn = true,
	}
end

local function shown(piece)
	while piece and piece:IsA("GuiObject") do
		if not piece.Visible then
			return false
		end
		piece = piece.Parent
	end
	return true
end

local function inside(piece, outer, slack)
	local a, b = piece.AbsolutePosition, outer.AbsolutePosition
	local c, d = a + piece.AbsoluteSize, b + outer.AbsoluteSize
	return a.X >= b.X - slack and a.Y >= b.Y - slack and c.X <= d.X + slack and c.Y <= d.Y + slack
end

local function apart(a, b)
	local p, q = a.AbsolutePosition, b.AbsolutePosition
	local r, s = p + a.AbsoluteSize, q + b.AbsoluteSize
	return r.X <= q.X + 0.5 or s.X <= p.X + 0.5 or r.Y <= q.Y + 0.5 or s.Y <= p.Y + 0.5
end

local function windowCard()
	for _, item in game:GetService("Players").LocalPlayer.PlayerGui:GetDescendants() do
		if item.Name == "CatPass" and item:FindFirstChild("Holder") then
			return item:FindFirstChild("Card", true)
		end
	end
	error("PassBright: the window did not open")
end

local function open(level, owned)
	for _, key in
		{
			"catPass",
			"catPassPaid",
			"catPassInfo",
			"passLayout",
			"passKeep",
			"passPanel",
			"passBright",
			"shortMenuFit",
			"cratePets",
			"crateWindow",
		}
	do
		h.flag(key, true)
	end
	passed = true
	h.UI.setCatPass(pass(level, owned), 199, true)
	h.UI.open("CatPass")
	h.UIShim.advance(3)
	return windowCard()
end

local function check(scene, card, sells)
	local track = card:FindFirstChild("Track", true)
	local tiles = 0
	for _, column in track:GetChildren() do
		for _, name in { "Free", "Paid" } do
			local tile = column:FindFirstChild(name)
			if tile then
				tiles += 1
				if tile:FindFirstChild("Chances", true) then
					error(`{scene}: a % stands on {column.Name}'s {name} card`)
				end
				if tile:FindFirstChildOfClass("UIGradient") == nil then
					error(`{scene}: {column.Name}'s {name} card is pale`)
				end
				for _, piece in tile:GetChildren() do
					if piece:IsA("GuiObject") and not inside(piece, tile, 0.5) then
						error(`{scene}: {piece.Name} runs out of {column.Name}'s {name} card`)
					end
				end
				local mark = tile:FindFirstChild("Tick") or tile:FindFirstChild("Lock")
				if mark and not apart(mark, tile:FindFirstChild("Pic")) then
					error(`{scene}: the {mark.Name} covers {column.Name}'s {name} picture`)
				end
			end
		end
	end
	if tiles ~= 60 then
		error(`{scene}: {tiles} cards, not 60`)
	end
	local unlock = card:FindFirstChild("UnlockRow", true)
	if shown(unlock) ~= sells then
		error(`{scene}: the Paid row's Unlock button is wrong for this player`)
	end
	if sells then
		if not inside(unlock, card, 0.5) or not apart(unlock, track) then
			error(`{scene}: the Unlock button is not whole beside the cards`)
		end
		if unlock.Price.Text ~= "199 Robux" then
			error(`{scene}: the Unlock button says "{unlock.Price.Text}"`)
		end
	end
	return unlock, track
end

return {
	scenes = {
		{
			"PassBright",
			function()
				check("PassBright", open(6, false), true)
			end,
		},
		{
			"PassBrightOwned",
			function()
				check("PassBrightOwned", open(4, true), false)
			end,
		},
		{
			"PassBrightEnd",
			function()
				local _, track = check("PassBrightEnd", open(6, false), true)
				track.CanvasPosition = Vector2.new(99999, 0)
				h.UIShim.advance(1)
			end,
		},
		{
			"PassBrightWear",
			function()
				game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_passNoWear", false) -- (issue 5342) it takes this page away
				h.flag("passWear", true)
				worn = true
				h.UI.setPassWear({
					owned = { outfit = { "BowTie", "FlowerCrown" }, theme = { "Mint" } },
					wear = { outfit = "BowTie" },
				})
				local card = open(6, false)
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.CatPassWindow")
					.showWear(true)
				h.UIShim.advance(1)
				if shown(card:FindFirstChild("UnlockRow", true)) then
					error("PassBrightWear: Unlock stands on the outfits page")
				end
			end,
		},
		{
			"PassBrightPress",
			function()
				if not listening then
					listening = true
					h.UI.onCatPassBuy(function()
						bought += 1
					end)
				end
				local unlock = check("PassBrightPress", open(6, false), true)
				if bought ~= 0 then
					error("PassBrightPress: the window asked to buy by itself")
				end
				h.UIShim.fire(h.UIShim.eventOf(unlock, "Activated"))
				h.UIShim.advance(0.5)
				if bought ~= 1 then
					error(`PassBrightPress: a press asked to buy {bought} times`)
				end
				bought = 0
			end,
		},
	},
	close = function()
		if worn then
			worn = false
			h.UIShim
				.require("StarterPlayer.StarterPlayerScripts.Client.UI.CatPassWindow")
				.showWear(false)
			h.UI.setPassWear(nil)
		end
		if passed then
			passed = false
			h.UI.setCatPass(nil, nil, false)
		end
	end,
}
