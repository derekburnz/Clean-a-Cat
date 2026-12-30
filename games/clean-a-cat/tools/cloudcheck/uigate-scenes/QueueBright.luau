--!nocheck
-- queueBright (issue 5207; Derek 2026-12-29: "make most of the menus have the proper colring contrast"): the Who's
-- next cards in strong colours. Fails when a card has no strong face or its cat's name is not white with an outline.
-- QueueBrightVip has a VIP and a special visitor in the line; one with their pale glow still on it fails.
local h = ...

local function open(cats, vip: boolean)
	h.flag("queueWindow", true)
	h.flag("queueBright", true)
	h.hud(true)
	local Rules = h.UIShim.require("ReplicatedStorage.Shared.QueueViewRules")
	local cards = Rules.cards(cats, h.indexEntries(), { Dryer = true })
	for _, card in cards do
		card.isNew = false -- no tag over the picture, as in PhoneFillQueue
	end
	if vip then
		cards[2].vip, cards[2].rarity = true, "Legendary"
		cards[3].special, cards[3].rarity = true, "Special"
		cards[2].heart = {
			since = workspace:GetServerTimeNow(),
			lasts = 600,
			stops = false,
			paused = false,
		}
	end
	h.UI.setQueue(cards, Rules.headline(cards, 1), { [2] = true })
	h.UI.open("Queue")
	h.UIShim.advance(0.3)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for place = 1, 3 do
		local card = gui.HUD.Root.Queue:FindFirstChild(`Customer{place}`, true)
		if card == nil or card:FindFirstChild("BrightFace") == nil then
			error(`queueBright: card {place} is pale`)
		end
		local faces = 0
		for _, child in card:GetChildren() do
			if child:IsA("UIGradient") then
				faces += 1
			end
		end
		if faces > 1 then
			error(`queueBright: card {place} has {faces} faces`)
		end
		local name = card.Head.Who:FindFirstChild("Name")
		local c = name.TextColor3
		if math.min(c.R, c.G, c.B) < 0.9 or name:FindFirstChildOfClass("UIStroke") == nil then
			error(`queueBright: the name on card {place} is not white with an outline`)
		end
	end
end

return {
	scenes = {
		{
			"QueueBright",
			function()
				open({ "Muffin", "Cotton", "Patches" }, false)
				-- opened again the cards are the same ones; with another cat first in line they are drawn anew
				local gui = game:GetService("Players").LocalPlayer
					:FindFirstChildOfClass("PlayerGui")
				local queue = gui.HUD.Root.Queue
				local before = queue:FindFirstChild("Customer1", true)
				h.UI.closeAll()
				h.UIShim.advance(0.3)
				h.UI.open("Queue")
				h.UIShim.advance(0.3)
				if queue:FindFirstChild("Customer1", true) ~= before then
					error("queueBright: opening the window again built its cards again")
				end
				h.UI.closeAll()
				open({ "Patches", "Cotton", "Muffin" }, false)
				local name = queue:FindFirstChild("Customer1", true).Head.Who:FindFirstChild("Name")
				if name.Text ~= "Patches" then
					error(`queueBright: the first card still says {name.Text}`)
				end
				h.UI.closeAll()
				open({ "Muffin", "Cotton", "Patches" }, false)
			end,
		},
		{
			"QueueBrightVip",
			function()
				open({ "Muffin", "Cotton", "Patches" }, true)
				-- (issue 5334) the quick bonus tag and the crown both show whole
				local gui = game:GetService("Players").LocalPlayer
					:FindFirstChildOfClass("PlayerGui")
				local card = gui.HUD.Root.Queue:FindFirstChild("Customer2", true)
				local tag = card:FindFirstChild("Quick", true)
				local crown = card:FindFirstChild("Crown", true)
				if tag == nil or not tag.Visible or crown == nil then
					error("queueBright: the VIP has no quick bonus tag or no crown")
				end
				local a, b = tag.AbsolutePosition, crown.AbsolutePosition
				local wide = math.min(a.X + tag.AbsoluteSize.X, b.X + crown.AbsoluteSize.X)
					- math.max(a.X, b.X)
				local high = math.min(a.Y + tag.AbsoluteSize.Y, b.Y + crown.AbsoluteSize.Y)
					- math.max(a.Y, b.Y)
				if wide > 2 and high > 2 then
					error(`queueBright: the quick bonus tag covers the crown by {wide} x {high} px`)
				end
			end,
		},
	},
}
