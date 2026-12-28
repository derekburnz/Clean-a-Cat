--!nocheck
-- ButtonPicsMore (issue 4268): the rest of the buttons that showed only words, each with its picture, one switch a
-- window. Helpers (helperPics), the Quests tabs (questTabPics), Supplies (supplyPics), Suds's own-word button
-- (bubblePics), the Shop info card's Close (infoClosePic), Send feedback and Send (feedbackSendPics), the Expedition
-- Desk (expeditionPics), the Hotel skip card (hotelSkipPics) and the Profile tabs (profileTabPics). Each fails when
-- a picture is missing, is not an uploaded image or leaves its button.
local h = ...

local UIShim = h.UIShim

local function gui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local function shown(piece)
	local node = piece
	while node and not node:IsA("PlayerGui") do
		if node:IsA("GuiObject") and not node.Visible then
			return false
		end
		if node:IsA("LayerCollector") and not node.Enabled then
			return false
		end
		node = node.Parent
	end
	return true
end

-- every shown button named `name` under the layer `layer` (its words in `says`, when given)
local function buttons(layer, name, says)
	local hud = gui():FindFirstChild("HUD")
	local top = hud and hud:FindFirstChild("Root")
	local root = (top and top:FindFirstChild(layer)) or gui():FindFirstChild(layer, true)
	assert(root, `no {layer} on screen`)
	local found = {}
	for _, piece in root:GetDescendants() do
		if
			piece.Name == name
			and piece:IsA("GuiButton")
			and shown(piece)
			and piece.AbsoluteSize.X > 0
			and (says == nil or string.find(piece.Text, says, 1, true))
		then
			table.insert(found, piece)
		end
	end
	return found
end

-- the picture `pic` inside `button`: a drawn image, on screen, big enough to read
local function wantPicture(button, picName, what)
	local holder = button:FindFirstChild(picName or "ButtonPic")
	assert(holder and holder.Visible, `{what}: no picture on the button`)
	local icon = holder:FindFirstChild("Icon")
	assert(
		icon and icon:IsA("ImageLabel") and icon.Image ~= "",
		`{what}: the picture is not an uploaded image`
	)
	local at, size = holder.AbsolutePosition, holder.AbsoluteSize
	local b, bs = button.AbsolutePosition, button.AbsoluteSize
	assert(size.X >= 12 and size.Y >= 12, `{what}: the picture is {size.X} px, too small to read`)
	assert(
		at.X >= b.X - 0.5
			and at.X + size.X <= b.X + bs.X + 0.5
			and at.Y >= b.Y - 0.5
			and at.Y + size.Y <= b.Y + bs.Y + 0.5,
		`{what}: the picture is not inside the button`
	)
end

local function wantAll(layer, name, says, what, least)
	local list = buttons(layer, name, says)
	assert(#list >= (least or 1), `{what}: {#list} on screen, wanted {least or 1}`)
	for _, button in list do
		-- with the comfort text size the words can fill a narrow button: they then stand alone, as before
		local pic = button:FindFirstChild("ButtonPic")
		local full = button.TextBounds.X > button.AbsoluteSize.X * 0.55
		if not (full and not (pic and pic.Visible)) then
			wantPicture(button, nil, what)
		end
	end
end

local function entry(id, text, goal, progress, coins, weekly)
	return {
		id = id,
		text = text,
		goal = goal,
		progress = progress,
		coins = coins,
		weekly = weekly,
		done = progress >= goal,
	}
end

-- The old quest rows and tabs these scenes check show only with questCards off (issue 4750; the new window's own scenes:
-- QuestCards.luau). Dev has the switch on, so it is held off here and put back.
local function oldRows(hold)
	local storage = game:GetService("ReplicatedStorage")
	storage:SetAttribute(
		"LiveFlag_questCards",
		not hold and storage:GetAttribute("UIGatePin_questCards") == true
	)
end

return {
	scenes = {
		{
			-- Jo hired (Level up), Sam hired, the next helper for hire (Hire)
			"ButtonPicsHelpers",
			function()
				for _, key in
					{
						"helpersWindow",
						"workers",
						"staffRename",
						"helperLooks",
						"helperStats",
						"helperPics",
					}
				do
					h.flag(key, true)
				end
				local HelperViewRules = UIShim.require("ReplicatedStorage.Shared.HelperViewRules")
				local values = { WorkerLevel_Jo = 4, WorkerMode_Jo = "leaving" }
				h.UI.setHelpers(
					HelperViewRules.rows(function(name)
						return values[name]
					end, {}),
					true,
					true
				)
				h.UI.open("Helpers")
				wantAll("Helpers", "Level", "Level up", "Level up")
				for _, hire in buttons("Helpers", "Hire") do
					wantPicture(hire, nil, "Hire")
				end
			end,
		},
		{
			"ButtonPicsQuestTabs",
			function()
				oldRows(true)
				for _, key in
					{
						"quests",
						"crateWindow",
						"questTabs",
						"dailyThree",
						"crateRow",
						"questTabPics",
					}
				do
					h.flag(key, true)
				end
				local QuestViewRules = UIShim.require("ReplicatedStorage.Shared.QuestViewRules")
				h.UI.setQuests(
					QuestViewRules.clean({
						entry("wash5", "Wash 5 customer cats", 5, 5, 50),
						entry("bow3", "Put a bow on 3 cats", 3, 2, 40),
						entry("wStars20", "Get 3 stars on 20 cats", 20, 4, 300, true),
					}),
					false,
					true
				)
				h.UI.open("Quests")
				h.UI.questTab("today")
				task.wait()
				for _, name in { "TabToday", "TabWeek" } do
					local list = buttons("Quests", name)
					assert(#list == 1, `no {name} pill`)
					wantPicture(list[1], "Pic", name)
					local word = list[1]:FindFirstChild("Label")
					local pic = list[1]:FindFirstChild("Pic")
					assert(
						word
							and word.AbsolutePosition.X
								>= pic.AbsolutePosition.X + pic.AbsoluteSize.X,
						`{name}: the word starts under the picture`
					)
				end
			end,
		},
		{
			-- one supply in use (the tick, "Using"), the rest with Use (the hand)
			"ButtonPicsSupplies",
			function()
				h.hud(true)
				for _, key in
					{
						"supplyCountByUse",
						"spaSupplies",
						"supplyRow",
						"supplyShop",
						"supplyUsing",
						"warmTheme",
						"windowFit",
						"supplyPics",
					}
				do
					h.flag(key, true)
				end
				h.UI.setCoins(254613)
				h.UI.setSupplies(
					{ BubbleShampoo = 7, SpeedySoap = 12, SilkRibbon = 0, CatnipBomb = 3 },
					{ "BubbleShampoo" },
					{
						{ rarity = "Rare", percent = 53.8 },
						{ rarity = "Epic", percent = 31 },
						{ rarity = "Legendary", percent = 15.2 },
					},
					254613
				)
				h.UI.closeAll()
				h.UI.open("Supplies")
				UIShim.advance(0.8)
				wantAll("Supplies", "Use", nil, "a supply's Use", 3)
				local using = buttons("Supplies", "Use", "Using")
				assert(#using == 1, "no Using button")
				local tick = using[1]:FindFirstChild("ButtonPic")
				if tick and tick.Visible then
					assert(using[1].Text == "Using", `Using shows two ticks: {using[1].Text}`)
				end
			end,
		},
		{
			"ButtonPicsBubble",
			function()
				h.hud(true)
				h.flag("sudsBubble", true)
				h.flag("bubblePics", true)
				h.UI.showLikeAsk("special", function() end)
				UIShim.advance(1)
				local list = buttons("SudsBubble", "Go", "Sure!")
				assert(#list == 1, "no Sure! button on Suds's card")
				wantPicture(list[1], "Picture", "Sure!")
			end,
		},
		{
			"ButtonPicsInfoClose",
			function()
				h.storeTabsState(false)
				for _, key in
					{
						"shopLook",
						"shopRevamp",
						"shopInfo",
						"passInfo",
						"allPasses",
						"infoClosePic",
					}
				do
					h.flag(key, true)
				end
				h.UI.setStore(
					{},
					nil,
					true,
					299,
					25,
					{ price = 399, each = 945, save = "Save 546 (58%)", owned = false }
				)
				h.UI.open("Shop")
				h.UI.showShopTab("Passes")
				h.UI.showShopInfo("GoldenSponge")
				wantAll("InfoCard", "Close", "Close", "the info card's Close")
			end,
		},
		{
			"ButtonPicsFeedback",
			function()
				h.hud(true)
				h.flag("feedback", true)
				h.flag("feedbackSendPics", true)
				h.flag("settingsCard", true)
				h.flag("settingsGrid", true)
				h.UI.setFeedback(true, 0, 3)
				h.UI.showSettings({
					music = 0.5,
					sounds = 0.5,
					lessShake = false,
					lessSparkle = false,
					hudSize = "normal",
					rareShouts = true,
				})
				h.UI.open("Settings")
				wantAll("Settings", "Feedback", nil, "Send feedback")
				h.UI.open("Feedback")
				UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.FeedbackCard")
					.pick("idea")
				UIShim.advance(1.5)
				wantAll("Feedback", "Send", "Send", "the Feedback card's Send")
			end,
		},
		{
			-- a crew back (Collect), then the crew page of a trip (Auto fill and the start button)
			"ButtonPicsExpeditions",
			function()
				for _, key in
					{
						"catHotel",
						"expansionDoor",
						"hotelExpeditions",
						"expeditionBoard",
						"expeditionPics",
					}
				do
					h.flag(key, true)
				end
				local t = os.time()
				local pets = {}
				for id, kind in
					{
						"Clover",
						"Ghost",
						"Ooze",
						"Glitch",
						"Angler",
						"Nebula",
						"Dragon",
						"Blaze",
						"Clover",
					}
				do
					table.insert(pets, { id = id, kind = kind, star = 1 })
				end
				h.UI.setExpeditions({
					open = true,
					wins = { easy = 3, medium = 1 },
					crews = {
						["2"] = { key = "easy", pets = { 9 }, startAt = t - 700, endsAt = t - 100 },
					},
					now = t,
					nextBow = "Silk",
				}, 0, pets)
				h.UI.open("Expeditions")
				wantAll("Expeditions", "Collect", "Collect", "Collect")
				local layer = gui():FindFirstChild("Expeditions", true)
				local trip = layer:FindFirstChild("Tripmedium", true)
				assert(trip, "no medium trip card")
				UIShim.fire(UIShim.eventOf(trip, "Activated"))
				-- the smallest phones have no room for the bolt beside "Auto fill": everywhere else it must show
				local best = buttons("Expeditions", "Best")
				assert(#best == 1, "no Auto fill on the crew page")
				if best[1].AbsoluteSize.X >= 110 then
					wantPicture(best[1], nil, "Auto fill")
				end
				local start = buttons("Expeditions", "Start")
				assert(#start == 1, "no start button on the crew page")
				if start[1].AbsoluteSize.X >= 130 then
					wantPicture(start[1], nil, `the start button ("{start[1].Text}")`)
				end
			end,
		},
		{
			"ButtonPicsHotelSkip",
			function()
				h.flag("hotelGroupSkip", true)
				h.flag("hotelSkipPics", true)
				h.UI.showHotelSkip()
				wantAll("HotelSkip", "Join", nil, "Join the group")
				wantAll("HotelSkip", "Later", nil, "No thanks")
			end,
		},
		{
			"ButtonPicsProfileTabs",
			function()
				h.flag("profile", true)
				h.flag("profileTabPics", true)
				h.UI.open("Profile")
				UIShim.advance(1)
				wantAll("Profile", "Tab_all", nil, "the All time tab")
				wantAll("Profile", "Tab_week", nil, "the This week tab")
			end,
		},
	},
	close = function()
		oldRows(false)
		h.UI.hideBubble()
		h.UI.close("HotelSkip")
		h.UI.close("Feedback")
	end,
}
