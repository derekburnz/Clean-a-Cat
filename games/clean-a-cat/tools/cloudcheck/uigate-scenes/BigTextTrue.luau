--!nocheck
-- BigTextTrue (issue 4512, switch bigTextTrue): Studio's Galaxy A06 with Roblox's largest text. The words of the menu
-- hid half of every picture, the price tag hid the "x2" on the coin offer, a long goal pushed Go onto the jump button,
-- the "80% off" tag ran under the "i" of its Shop card and the favourite ask lay over the goal card once the text size
-- was changed with the card up. Each scene fails there with the switch off (a06bigdev); every size draws them. The
-- pictures of the menu are also the gate's own rule `coverhud`.
local h = ...

local BOOST = {
	key = "DoubleCoins",
	icon = "ShopCoins2x",
	price = 5,
	caption = "5 Robux",
	says = "2x Coins for 5 Robux: see it in the Shop",
}

local function on(keys)
	for _, key in { "textSizeFit", "bigTextMenus", "bigTextHud", "bigTextTrue" } do
		h.flag(key, true)
	end
	for _, key in keys do
		h.flag(key, true)
	end
end

local function find(name, root)
	local gui = root or game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	return gui:FindFirstChild(name, true)
end

local function bottom(piece)
	return piece.AbsolutePosition.Y + piece.AbsoluteSize.Y
end

local GOAL = {
	"gameHud",
	"questTracker",
	"guideQuest",
	"gettingStarted",
	"goalTapAll",
	"goalCardFill",
	"goalCardPanel",
	"mainQuest",
	"hudDeclutter",
	"goalPath",
}

local function goal(id)
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	for index, step in GuideRules.PATH do
		if step.id == id then
			h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + index, 0, false))
			return
		end
	end
	error("BigTextTrue: no goal " .. id)
end

return {
	scenes = {
		{
			-- the menu, the 2x coins offer and a long goal, as a new player sees them
			"BigTextTrueHud",
			function()
				on({
					"gameHud",
					"hudQuick",
					"hudPolish",
					"coinBoostButton",
					"boostPrice",
					"boostBeside",
					"phoneMenu",
					"goalTouch",
				})
				on(GOAL)
				h.allButtons(true)
				h.UI.setCoins(1240)
				h.UI.setWashStage(nil)
				h.UI.setCoinBoost(BOOST)
				goal("special1")
				h.UIShim.advance(1)
				local button = find("CoinBoost")
				local tag, picture =
					button:FindFirstChild("Caption"), button:FindFirstChild("IconBox")
				if
					tag.AbsolutePosition.Y
					< picture.AbsolutePosition.Y + picture.AbsoluteSize.Y * 0.72
				then
					error("BigTextTrueHud: the price tag covers the picture's x2")
				end
				local card = find("QuestTracker")
				local act = find("GoalButton", card)
				-- Roblox's jump button on a small screen starts 90 px over the bottom
				local screenW, screenH, inset = h.UIShim.screen()
				if
					math.min(screenW, screenH) <= 500
					and act
					and bottom(act) + inset > screenH - 90
				then
					error(`BigTextTrueHud: Go ends at {bottom(act) + inset}, on the jump button`)
				end
			end,
		},
		{
			"BigTextTrueShop",
			function()
				h.storeTabsState(true)
				on({
					"codes",
					"shopLook",
					"looksPacks",
					"catPass",
					"shopOneBar",
					"shopTrim",
					"shopCards",
					"smallFit",
				})
				h.UI.open("Shop")
				h.UI.showShopTab("Featured")
				h.UIShim.advance(0.6)
				local seen = 0
				for _, chip in h.UI.windowFrame("Shop"):GetDescendants() do
					if chip.Name == "Sale" or chip.Name == "Tag" then
						seen += 1
						local top = chip.Parent and chip.Parent.Parent
						local dot = top and top:FindFirstChild("Info")
						local name = chip.Parent and chip.Parent:FindFirstChild("Name")
						local right = chip.AbsolutePosition.X + chip.AbsoluteSize.X
						if
							dot
							and right > dot.AbsolutePosition.X + dot.AbsoluteSize.X * 0.3
							and chip.AbsolutePosition.Y < bottom(dot) - dot.AbsoluteSize.Y * 0.3
						then
							error("BigTextTrueShop: a tag runs under the card's i")
						end
						if
							name
							and top
							and name.AbsolutePosition.Y < top.AbsolutePosition.Y - 8
						then
							error(
								`BigTextTrueShop: "{name.Text}" is pushed over the top of its card`
							)
						end
					end
				end
				if seen == 0 then
					error("BigTextTrueShop: no card with a tag on Featured")
				end
			end,
		},
		{
			-- the text size changed in Roblox's menu while the favourite ask is up. (On a laptop, where Studio showed it,
			-- the shim places the card again by itself, so only the phone fails here with the switch off.)
			"BigTextTrueChange",
			function()
				on({ "sudsBubble", "calmCards", "likeOneX", "bubblePics", "plainWords" })
				on(GOAL)
				h.UI.setCoins(1240)
				h.UI.setWashStage(nil)
				goal("special1")
				h.UIShim.setTextSize("Medium")
				local Rules = h.UIShim.require("ReplicatedStorage.Shared.FavouriteAskRules")
				h.UI.showBubble(table.clone(Rules.BUBBLE))
				h.UIShim.advance(1)
				h.UIShim.setTextSize("Largest")
				h.UIShim.advance(1)
				local card, tracker = find("SudsBubble"), find("QuestTracker")
				local a0, a1 = card.AbsolutePosition, card.AbsolutePosition + card.AbsoluteSize
				local b0, b1 =
					tracker.AbsolutePosition, tracker.AbsolutePosition + tracker.AbsoluteSize
				h.UIShim.setTextSize(nil)
				if
					card.Visible
					and tracker.Visible
					and math.min(a1.X, b1.X) - math.max(a0.X, b0.X) > 0.5
					and math.min(a1.Y, b1.Y) - math.max(a0.Y, b0.Y) > 0.5
				then
					error(
						`BigTextTrueChange: the favourite ask ({a0} to {a1}) lies over the goal card ({b0} to {b1})`
					)
				end
			end,
		},
	},
	close = function()
		h.UIShim.setTextSize(nil)
		h.UI.hideBubble()
		h.UI.setGuide(nil)
		h.UI.setCoinBoost(nil)
		h.UI.closeAll()
	end,
}
