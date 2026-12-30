--!nocheck
-- BigTextHud (issue 4383, switch bigTextHud): the HUD's cards with Roblox's largest text. Drawn at every size; the
-- faults show at phonecomfort, the gate's size with the largest text, where each scene fails with the switch off:
-- Suds's card and the like card with a title cut or over the line under it, the tutorial's step pill over the lit
-- button, and the 2x coins price tag over its picture.
local h = ...

local BOOST = {
	key = "DoubleCoins",
	icon = "ShopCoins2x",
	price = 25,
	caption = "25 Robux",
	says = "2x Coins for 25 Robux: see it in the Shop",
}

local function on(keys)
	h.flag("bigTextHud", true)
	h.flag("textSizeFit", true)
	h.flag("gameHud", true)
	for _, key in keys do
		h.flag(key, true)
	end
end

local function gui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

-- the card's title and line each hold their words, one under the other, inside the card
local function checkCard(scene)
	local card = gui():FindFirstChild("SudsBubble", true)
	assert(card and card.Visible, `{scene}: the card does not show`)
	local title, line = card:FindFirstChild("Title", true), card:FindFirstChild("Line", true)
	for _, words in { title, line } do
		if not words.TextFits then
			error(`{scene}: "{words.Text}" does not fit its room`)
		end
	end
	if title.AbsolutePosition.Y + title.AbsoluteSize.Y > line.AbsolutePosition.Y + 6 then
		error(`{scene}: the title's room lies over the line`)
	end
	if
		line.AbsolutePosition.Y + line.AbsoluteSize.Y
		> card.AbsolutePosition.Y + card.AbsoluteSize.Y
	then
		error(`{scene}: the line runs out of the card`)
	end
	-- the words are never a tall thin column: the button goes under them when that makes a shorter card
	local button = card:FindFirstChild("Go", true)
	local under = button.AbsolutePosition.Y >= line.AbsolutePosition.Y + line.AbsoluteSize.Y - 1
	local beside = button.AbsolutePosition.X >= line.AbsolutePosition.X + line.AbsoluteSize.X - 1
	if not (under or beside) then
		error(`{scene}: the button lies over the words`)
	end
	if card.AbsoluteSize.Y > card.AbsoluteSize.X * 0.62 then
		error(
			`{scene}: the card is {card.AbsoluteSize.Y} high for a width of {card.AbsoluteSize.X}`
		)
	end
end

return {
	scenes = {
		{
			"BigTextSuds",
			function()
				on({ "sudsBubble", "contextAsks", "bubbleTitle", "showMePic" })
				h.UI.setWashStage(nil)
				local BubbleRules = h.UIShim.require("ReplicatedStorage.Shared.BubbleRules")
				h.UI.showBubble(BubbleRules.pick({ firstCustomer = true }, {}, function(name)
					return name == BubbleRules.CONTEXT_FLAG
				end))
				h.UIShim.advance(1)
				checkCard("BigTextSuds")
			end,
		},
		{
			"BigTextLike",
			function()
				on({ "sudsBubble", "bubbleTitle", "bubblePics" })
				h.UI.setWashStage(nil)
				h.UI.showLikeAsk("helper", function() end)
				h.UIShim.advance(1)
				checkCard("BigTextLike")
			end,
		},
		{
			"BigTextTip",
			function()
				on({
					"catIndexWindow",
					"tutorialDim",
					"tutorialTip",
					"noStepCount",
					"oneTracker",
				})
				h.UI.setCoins(58)
				h.UI.setWashStage(nil)
				h.UI.setTip({ step = 3, total = 3, say = "Open your Index" })
				h.UI.pointAt("CatIndex", "Tap Index")
				h.UIShim.advance(0.5)
				-- the words stay the size of the normal text, so the pill keeps short of the menu's three columns
				local words = gui():FindFirstChild("TipLine", true):FindFirstChild("Say", true)
				local largest = game:GetService("GuiService").PreferredTextSize
					== Enum.PreferredTextSize.Largest
				if largest and words.TextBounds.Y > 32 then
					error(
						"BigTextTip: the step pill grows with the text, over the button it is about"
					)
				end
			end,
		},
		{
			"BigTextOffer",
			function()
				on({
					"hudQuick",
					"hudPolish",
					"coinBoostButton",
					"boostPrice",
					"boostBeside",
					"phoneMenu",
				})
				h.allButtons(true)
				h.UI.setCoins(999999)
				h.UI.setWashStage(nil)
				h.UI.setCoinBoost(BOOST)
				h.UIShim.advance(0.5)
				local button = gui():FindFirstChild("CoinBoost", true)
				local tag, picture =
					button:FindFirstChild("Caption"), button:FindFirstChild("IconBox")
				if
					tag.BackgroundTransparency < 1
					and tag.AbsolutePosition.Y
						< picture.AbsolutePosition.Y + picture.AbsoluteSize.Y * 0.72
				then
					error("BigTextOffer: the price tag covers the picture's x2")
				end
			end,
		},
	},
	close = function()
		h.UI.hideBubble()
		h.UI.setTip(nil)
		h.UI.clearPointer()
		h.UI.setCoinBoost(nil)
		h.UI.closeAll()
	end,
}
