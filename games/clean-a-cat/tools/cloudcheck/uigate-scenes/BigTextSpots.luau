--!nocheck
-- BigTextSpots (issue 4473, switch bigTextSpots): with Roblox's largest text the banner of a day event that starts and the
-- join's "+N while away" pill were too wide for Roblox's top bar row, dropped under it and lay over the coins and the
-- quick menu. Each scene fails while its piece lies over the coin pill or a quick menu button, and the banner's while it
-- is far wider than its words. Only a size with larger text can show it; at the normal text size they only draw. The
-- gate's phone with the largest text is wide enough for the pill: 667 x 375 is the size that shows that one.
-- BigSpotsBooth: a sold out Snow Crate's chance ran under Odds on a PC, as "All bought" is wider than the price.
local h = ...

local booth = false -- the Winter Bells window is open for a scene here

local MENU = { "Shop", "Build", "Index", "Helpers", "Pets", "Quests" }

local function gui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local function box(piece)
	local at, size = piece.AbsolutePosition, piece.AbsoluteSize
	return at.X, at.Y, at.X + size.X, at.Y + size.Y
end

local function over(a, b)
	local ax, ay, bx, by = box(a)
	local cx, cy, dx, dy = box(b)
	return math.min(bx, dx) - math.max(ax, cx), math.min(by, dy) - math.max(ay, cy)
end

local function clear(scene, piece)
	if piece == nil or not piece.Visible or piece.AbsoluteSize.X <= 0 then
		error(`{scene}: it does not show`)
	end
	if
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Comfort").textScale() <= 1
	then
		return
	end
	local side = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
	local others = { Coins = gui():FindFirstChild("Coins", true) }
	for _, name in MENU do
		others[name] = side.find(name)
	end
	if others.Coins == nil then
		error(`{scene}: no coin pill to check against`)
	end
	for name, other in others do
		local across, down = over(piece, other)
		if across > 0.5 and down > 0.5 then
			error(string.format("%s: it lies %.0f x %.0f px over %s", scene, across, down, name))
		end
	end
end

-- A phone's top bar row may hold the banner even far too wide, so its words' box is held to the words as well.
local function snug(scene, banner)
	local Kit = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Kit")
	local size = Vector2.new(10000, 1000)
	local need = 0
	for name, text in { Title = 22, Says = 19 } do
		local label = banner:FindFirstChild(name, true)
		local wide = game:GetService("TextService"):GetTextSize(label.Text, text, Kit.FONT, size).X
		need = math.max(need, wide)
	end
	local has = banner:FindFirstChild("Title", true).Size.X.Offset
	if has > need * 1.3 + 5 then
		error(string.format("%s: %.0f design px for words that need %.0f", scene, has, need))
	end
end

local function hud()
	h.flag("textSizeFit", true) -- the measured text sizes dev and live have
	h.allButtons(true)
	h.hud(true)
	h.UI.setCoins(999999)
end

return {
	scenes = {
		{
			"BigSpotsDay",
			function()
				for _, name in
					{
						"dayEvents",
						"dayTheme",
						"eventIcons",
						"eventTimeLeft",
						"hudDeclutter",
						"dayStart",
					}
				do
					h.flag(name, true)
				end
				h.flag("bigTextSpots", true)
				hud()
				local ReplicatedStorage = game:GetService("ReplicatedStorage")
				local now = workspace:GetServerTimeNow()
				ReplicatedStorage:SetAttribute("DayEvent", nil)
				ReplicatedStorage:SetAttribute("DayEventEnds", nil)
				ReplicatedStorage:SetAttribute("DayEventNext", "BigTips")
				ReplicatedStorage:SetAttribute("DayEventNextAt", now)
				ReplicatedStorage:SetAttribute("DayEventEnds", now + 15 * 60)
				ReplicatedStorage:SetAttribute("DayEvent", "BigTips")
				h.UIShim.advance(0.6)
				local banner = gui():FindFirstChild("DayStart", true)
				clear("BigSpotsDay", banner)
				snug("BigSpotsDay", banner)
			end,
		},
		{
			"BigSpotsAway",
			function()
				for _, name in
					{ "awayCoins", "helperAway", "hudDeclutter", "awayLineClear", "awayTop" }
				do
					h.flag(name, true)
				end
				h.flag("bigTextSpots", true)
				hud()
				h.UI.setAwayLine("+999,999 while away", nil, true)
				h.UIShim.advance(0.2)
				local AwayTop =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.AwayTop")
				clear("BigSpotsAway", AwayTop.shown())
			end,
		},
		{
			"BigSpotsBooth",
			function()
				for _, name in
					{
						"christmasEvent",
						"snowCrate",
						"eventGacha",
						"eventClear",
						"textSizeFit",
						"bigTextSpots",
					}
				do
					h.flag(name, true)
				end
				h.UI.setWashStage(nil)
				local GuiService = game:GetService("GuiService")
				local before = GuiService.PreferredTextSize
				GuiService.PreferredTextSize = Enum.PreferredTextSize.Largest
				local BellViewRules = h.UIShim.require("ReplicatedStorage.Shared.BellViewRules")
				h.UI.setBells(BellViewRules.pill(true, true, 1240, 120, false, false), {
					bells = "1,240",
					gift = false,
					rows = BellViewRules.rows({}, 1240),
					presents = {},
					snow = BellViewRules.snow(true, true, 4, 1240, "Crate", "12%"),
				})
				h.UI.open("EventBooth")
				booth = true
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.EventBoothWindow")
					.setGacha(true)
				h.UIShim.advance(0.5)
				local card = gui():FindFirstChild("SnowCrateRow", true)
					or gui():FindFirstChild("SnowCrate", true)
				local odds = card:FindFirstChild("Odds", true)
				local over, text = nil, nil
				for _, item in card:GetDescendants() do
					if item:IsA("TextLabel") and string.find(item.Text, "Epic or better") then
						text = item.Text
						over = item.AbsolutePosition.X
							+ item.AbsoluteSize.X
							- odds.AbsolutePosition.X
						break
					end
				end
				-- last: an open window draws again at the size it is put back to (issue 4673)
				GuiService.PreferredTextSize = before
				if over == nil then
					error("BigSpotsBooth: no chance on the Snow Crate")
				elseif over > 0.5 or string.find(text, "A pet!") then
					error(string.format('BigSpotsBooth: "%s" ends %.0f px past Odds', text, over))
				end
			end,
		},
	},
	close = function()
		if booth then
			booth = false
			h.UI.close("EventBooth")
			h.UIShim
				.require("StarterPlayer.StarterPlayerScripts.Client.UI.EventBoothWindow")
				.setGacha(false)
		end
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.DayStart").stop()
		h.UI.setAwayLine(nil)
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		for _, name in { "DayEvent", "DayEventEnds", "DayEventNext", "DayEventNextAt" } do
			ReplicatedStorage:SetAttribute(name, nil)
		end
	end,
}
