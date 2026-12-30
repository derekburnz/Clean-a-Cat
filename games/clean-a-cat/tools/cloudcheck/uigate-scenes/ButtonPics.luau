--!nocheck
-- ButtonPics (issue 4263): the buttons that showed only words, each with its picture, one switch each. ShowMe: Suds's
-- "Show me" with the guide arrow (showMePic). Redeem: the Shop's Codes tab, the ticket on Redeem (redeemPic).
-- GiftAll: the Play gifts board, the gift on Claim all with its red count on the corner (giftAllPic). IndexTabs: the
-- Index, a picture on each tab (tabPics). PassAll: the CatPass, the gift on Claim all (passAllPic). Each fails when its picture is missing or does not stand left of the words.
local h = ...

local UIShim = h.UIShim
local BubbleRules = UIShim.require("ReplicatedStorage.Shared.BubbleRules")

local function gui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local function isOn(name: string): boolean
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

-- the picture `holder` shows: a drawn image, on screen, inside `button`
local function wantPicture(holder, button, what)
	assert(holder and holder.Visible, `{what}: no picture on the button`)
	local icon = holder:FindFirstChild("Icon")
	assert(
		icon and icon:IsA("ImageLabel") and icon.Image ~= "",
		`{what}: the picture is not an uploaded image`
	)
	local at, size = holder.AbsolutePosition, holder.AbsoluteSize
	local b, bs = button.AbsolutePosition, button.AbsoluteSize
	assert(size.X >= 16 and size.Y >= 16, `{what}: the picture is {size.X} px, too small to read`)
	assert(
		at.X >= b.X and at.X + size.X <= b.X + bs.X and at.Y >= b.Y and at.Y + size.Y <= b.Y + bs.Y,
		`{what}: the picture is not inside the button`
	)
end

return {
	scenes = {
		{
			"ButtonPicsShowMe",
			function()
				h.allButtons(true)
				h.flag("sudsBubble", true)
				h.flag("sudsQuickTip", true)
				h.flag("showMePic", true)
				h.UI.showBubble(BubbleRules.asQuick(BubbleRules.get("newSoap"), true, isOn))
				local button = gui():FindFirstChild("Go", true)
				assert(
					button and button.Text == BubbleRules.SHOW_ME,
					"no Show me button on Suds's card"
				)
				wantPicture(button:FindFirstChild("Picture"), button, "Show me")
			end,
		},
		{
			"ButtonPicsRedeem",
			function()
				h.storeTabsState(false)
				h.flag("codes", true)
				h.flag("shopLook", true)
				h.flag("codesTidy", true)
				h.flag("redeemPic", true)
				h.UI.setCodes(nil, nil, {})
				h.UI.open("Shop")
				h.UI.showShopTab("Codes")
				local button = gui():FindFirstChild("Redeem", true)
				assert(button, "no Redeem button on the Codes tab")
				wantPicture(button:FindFirstChild("ButtonPic"), button, "Redeem")
			end,
		},
		{
			"ButtonPicsGiftAll",
			function()
				h.allButtons(true)
				h.flag("windowFit", true)
				h.flag("giftLook", true)
				h.flag("playGiftSteps", true)
				h.flag("claimAll", true)
				-- the board and its top card, as dev and live show the window (the older hero card has a gift of its own)
				h.flag("giftBoard", true)
				h.flag("giftTop", true)
				h.flag("giftAllPic", true)
				local ladder =
					UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PlayGiftLadder")
				ladder.setShown(true)
				ladder.set(650, 0)
				h.UI.open("PlayGifts")
				local button
				for _, piece in gui():GetDescendants() do
					if
						(piece.Name == "ClaimAll" or piece.Name == "Claim")
						and piece:IsA("TextButton")
						and piece.Visible
						and piece.AbsoluteSize.X > 0
						and piece:FindFirstChild("Count")
					then
						button = piece
					end
				end
				assert(button, "no Claim all on the Play gifts board")
				-- with the comfort text size the words can fill the button's third of the strip: they then stand alone
				local pic = button:FindFirstChild("ButtonPic")
				local full = button.TextBounds.X > button.AbsoluteSize.X * 0.6
				if not (full and not (pic and pic.Visible)) then
					wantPicture(pic, button, "Claim all")
				end
				local count = button:FindFirstChild("Count")
				assert(count, "Claim all has no red count")
				local middle = count.AbsolutePosition.X + count.AbsoluteSize.X / 2
				assert(
					math.abs(middle - button.AbsolutePosition.X) <= 12,
					`the red count left Claim all's corner: its middle is {middle - button.AbsolutePosition.X} px in`
				)
			end,
		},
		{
			"ButtonPicsIndexTabs",
			function()
				h.hud(true)
				h.UI.setCoins(999999)
				for _, name in
					{
						"catIndexWindow",
						"indexTabs",
						"indexOneList",
						"indexLegend",
						"legendPolish",
						"indexQuick",
						"indexMilestones",
						"indexNext",
						"claimAll",
						"claimAllMiddle",
						"claimAllTop",
						"indexNoGoals",
						"indexPlainBar",
						"tabPics",
					}
				do
					h.flag(name, true)
				end
				local entries = h.indexMilestoneEntries(5)
				h.UI.setIndex(entries, { Muffin = true }, 2)
				h.UI.setIndexMilestones(h.indexMilestoneRows(entries, {}), {})
				h.UI.open("CatIndex")
				h.UI.showIndexTab("Cats", nil, nil)
				h.UIShim.advance(0.5) -- open and still: words held at a size (issue 4512) are too wide while it pops open
				local tabs = gui():FindFirstChild("TopRow", true).Tabs
				-- every tab or none: where the longest name has no room beside a picture the tabs stay words only
				local any, every = false, true
				for _, name in { "Cats", "Pets", "Cosmetics" } do
					local tab = tabs:FindFirstChild(name)
					assert(tab, `no {name} tab`)
					if tab:FindFirstChild("TabPic", true) then
						any = true
					else
						every = false
					end
				end
				assert(any == every, "some Index tabs have a picture and some do not")
				assert(
					any or tabs.Cosmetics.AbsoluteSize.X < 150,
					"the Index tabs are wide and show no pictures"
				)
				for _, name in if any then { "Cats", "Pets", "Cosmetics" } else {} do
					local tab = tabs:FindFirstChild(name)
					wantPicture(tab:FindFirstChild("TabPic", true), tab, `the {name} tab`)
					local words = tab:FindFirstChild("Name", true)
					local pic = tab:FindFirstChild("TabPic", true)
					assert(
						words.TextBounds.X <= words.AbsoluteSize.X + 1,
						`the {name} tab's name is cut off`
					)
					assert(
						words.AbsolutePosition.X >= pic.AbsolutePosition.X + pic.AbsoluteSize.X,
						`the {name} tab's words start under its picture`
					)
				end
			end,
		},
		{
			-- the CatPass with three rewards waiting: the gift on Claim all, the red count still inside its right end.
			-- A head row button cut to its words (a short phone) may keep them alone; a wider one must show the gift.
			"ButtonPicsPassAll",
			function()
				h.flag("catPass", true)
				h.flag("catPassPaid", true)
				h.flag("christmasEvent", true)
				h.flag("passAllPic", true)
				workspace:SetAttribute("ChristmasOn", true)
				h.UI.setCatPass({
					season = 1,
					daysLeft = 17,
					points = 328,
					level = 3,
					inLevel = 28,
					free = {},
					paid = {},
					owned = false,
					paidOn = true,
				}, 199, true)
				h.UI.open("CatPass")
				h.UIShim.advance(1)
				local button
				for _, piece in gui():GetDescendants() do
					if
						piece.Name == "ClaimAll"
						and piece:IsA("TextButton")
						and piece.Visible
						and piece.AbsoluteSize.X > 0
					then
						button = piece
					end
				end
				assert(button, "no Claim all in the CatPass with rewards waiting")
				local pic = button:FindFirstChild("ButtonPic")
				if button.Size.X.Offset >= 190 then
					wantPicture(pic, button, "the CatPass Claim all")
				end
				local count = button:FindFirstChild("Count")
				if count and count.Visible then
					local right = count.AbsolutePosition.X + count.AbsoluteSize.X
					local edge = button.AbsolutePosition.X + button.AbsoluteSize.X
					assert(
						right <= edge and edge - right <= 14,
						`the red count left Claim all's right end: {edge - right} px from the edge`
					)
				end
			end,
		},
	},
	close = function()
		workspace:SetAttribute("ChristmasOn", nil)
		local ladder = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PlayGiftLadder")
		ladder.setShown(false)
	end,
}
