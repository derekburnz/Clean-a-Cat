--!nocheck
-- StarterStack (issue 4747, switch starterStack; Derek 2026-12-27: "shows a stack of a couple of the items together with
-- a rainbow on the robux ... (do that also for 2x money text) and the coloring changes so its easy to see and have a
-- timer"): the Starter Pack's pile on every screen. Each scene fails (a script error, which the gate counts) when a
-- thing the pack holds is missing from it, the time or the price is not on it, the old card or button shows too, a tap
-- is under 44 px, or it comes over a menu button, the 2x money, the goal card, the coins or the thumbs' places.
--   StarterStackHud      the pile with the widest count of coins, the time following the next second, both rainbows
--                        moving, and one buy ask for one tap; the "i" opens the window and asks for nothing
--   StarterStackStill    the same with Reduced Motion: the rainbow stands still
--   StarterStackHidden   in a wash nothing of it shows and no colour is written
--   StarterStackAlone    with every coin pass bought: it stands beside the coins
--   StarterStackTv       on a TV with a touch screen: just left of the 2x money, not over it (its edges are kept clear)
local h = ...

local HUD = "StarterPlayer.StarterPlayerScripts.Client.UI.HUD."
local player = game:GetService("Players").LocalPlayer
local TAP = 44

local function hud(name)
	return h.UIShim.require(HUD .. name)
end

local function shared(name)
	return h.UIShim.require("ReplicatedStorage.Shared." .. name)
end

local function shownIn(piece)
	local gui = player:FindFirstChildOfClass("PlayerGui")
	local up = piece
	while up and up ~= gui do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		up = up.Parent
	end
	return up == gui
end

local function box(piece)
	local at, size = piece.AbsolutePosition, piece.AbsoluteSize
	return { at.X, at.Y, at.X + size.X, at.Y + size.Y }
end

local function apart(what, a, name, b)
	if a[1] < b[3] and b[1] < a[3] and a[2] < b[4] and b[2] < a[4] then
		error(
			string.format(
				"starterStack: %s (%.0f %.0f %.0f %.0f) is over %s (%.0f %.0f %.0f %.0f)",
				what,
				a[1],
				a[2],
				a[3],
				a[4],
				name,
				b[1],
				b[2],
				b[3],
				b[4]
			)
		)
	end
end

local function setUp(boost)
	h.allButtons(true)
	for _, name in
		{
			"hudTidy",
			"hudQuick",
			"hudPolish",
			"topIconRow",
			"topRightClear",
			"hudDeclutter",
			"hudCompact",
			"starterCard",
			"starterPet",
			"starterFloat",
			"starterStay",
			"starterSolid",
			"starterPlain",
			"starterNoClock",
			"starterTile",
			"starterTriple",
			"starterBuilder",
			"questTracker",
			"guideQuest",
			"goalCardPanel",
			"goalEdge",
			"thumbClear",
			"phoneMenu",
			"petsLeft",
			"inviteTop",
			"inviteChip",
			"oneInvite",
			"coinBoostButton",
			"boostPrice",
			"boostPriceBelow",
			"boostBuyNow",
			"boostBeside",
			"offerBeside",
			"starterTwenty",
			"starterStack",
		}
	do
		h.flag(name, true)
	end
	local GuideRules, GuideViewRules = shared("GuideRules"), shared("GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
	h.UI.setCoins(999999)
	h.UI.setCoinBoost(if boost
		then {
			key = "DoubleCoins",
			icon = "ShopCoins2x",
			price = 5,
			caption = "5 Robux",
			says = "2x Coins for 5 Robux",
		}
		else nil)
	h.UI.setSideNote("Starter", "20:00")
	h.UIShim.advance(1)
	h.UI.setSideNote("Starter", "19:35")
	h.UIShim.advance(2)
end

local function card()
	local found = player.PlayerGui:FindFirstChild("StarterStack", true)
	if found == nil or not shownIn(found) then
		error("starterStack: the pile is not on screen")
	end
	return found
end

local function check(boost)
	local mine = card()
	for _, piece in shared("StarterStackRules").pile(shared("LiveFlags").isOn) do
		local thing = mine:FindFirstChild(piece.icon, true)
		if thing == nil or not thing:FindFirstChildWhichIsA("GuiObject") then
			error(`starterStack: {piece.icon} is not in the pile`)
		end
	end
	local time, price = mine:FindFirstChild("Time", true), mine:FindFirstChild("Price", true)
	if time.Text ~= "19:35" or not shownIn(time) then
		error(`starterStack: the time says "{time.Text}"`)
	end
	if not string.find(price.Text, "^%d+ \u{E002}$") then
		error(`starterStack: the price says "{price.Text}"`)
	end
	apart("the time", box(time), "the price", box(price))
	for _, name in { "StarterAd" } do
		local old = player.PlayerGui:FindFirstChild(name, true)
		if old and shownIn(old) then
			error("starterStack: the old card shows too")
		end
	end
	for _, button in mine:GetDescendants() do
		if
			button:IsA("GuiButton")
			and math.min(button.AbsoluteSize.X, button.AbsoluteSize.Y) < TAP
		then
			error(`starterStack: {button.Name} is under {TAP} px`)
		end
	end
	local at = box(mine)
	local edge = 3 -- the words' outline
	for _, words in { time, price } do
		local b = box(words)
		at = {
			math.min(at[1], b[1] - edge),
			math.min(at[2], b[2] - edge),
			math.max(at[3], b[3] + edge),
			math.max(at[4], b[4] + edge),
		}
	end
	local menu = player.PlayerGui:FindFirstChild("SideButtons", true)
	for _, button in menu:GetDescendants() do
		if button:IsA("GuiButton") and shownIn(button) then
			if button.Name == "Starter" then
				error("starterStack: the menu's Starter button shows too")
			end
			apart("the pile", at, button.Name, box(button))
		end
	end
	local spot = hud("SideButtons").find("CoinBoost")
	if boost then
		if spot == nil or not shownIn(spot) then
			error("starterStack: the 2x money is not on screen")
		end
		apart("the pile", at, "the 2x money", box(spot))
	end
	apart("the pile", at, "the coins", box(player.PlayerGui:FindFirstChild("Coins", true)))
	local goal = hud("QuestTracker").box()
	if goal and goal.Visible then
		apart("the pile", at, "the goal card", box(goal))
	end
	if game:GetService("UserInputService").TouchEnabled then
		local area = workspace.CurrentCamera.ViewportSize
			- Vector2.new(0, game:GetService("GuiService"):GetGuiInset().Y)
		for index, zone in shared("ShowHowRules").touchZones(area) do
			apart(
				"the pile",
				at,
				if index == 1 then "the thumbstick" else "the jump button",
				{ zone.min.X, zone.min.Y, zone.max.X, zone.max.Y }
			)
		end
	end
	return mine
end

-- The colours of every word that has the rainbow now.
local function colours()
	local out = {}
	for _, piece in player.PlayerGui:GetDescendants() do
		if piece:IsA("UIGradient") and piece.Name == "Rainbow" then
			table.insert(out, { piece = piece, was = tostring(piece.Color) })
		end
	end
	return out
end

local function moved(list)
	local count = 0
	for _, each in list do
		if tostring(each.piece.Color) ~= each.was then
			count += 1
		end
	end
	return count
end

-- A TV that says it has a touch screen (Studio's Android TV does): the offers stand beside the 2x money there too.
local function touch(on)
	game:GetService("UserInputService").TouchEnabled = on
	h.flag("offerBeside", false) -- a flip places everything again
	h.flag("offerBeside", true)
	h.UIShim.advance(2)
end

local bought = 0
local heard = false
local function reduced(on)
	local GuiService = game:GetService("GuiService")
	GuiService.ReducedMotionEnabled = on
end

return {
	scenes = {
		{
			"StarterStackHud",
			function()
				setUp(true)
				local mine = check(true)
				local list = colours()
				if #list ~= 3 then
					error(
						`starterStack: {#list} words have the rainbow, not the price, the x2 and its price`
					)
				end
				h.UIShim.advance(0.5)
				if moved(list) ~= 3 then
					error(`starterStack: {moved(list)} of 3 rainbows move`)
				end
				if not heard then
					heard = true
					h.UI.onStarterBuy(function()
						bought += 1
					end)
				end
				bought = 0
				h.UIShim.fire(h.UIShim.eventOf(mine:FindFirstChild("Buy"), "Activated"))
				if bought ~= 1 or h.UI.isOpen("Starter") then
					error(`starterStack: one tap asked {bought} times`)
				end
				h.UIShim.fire(h.UIShim.eventOf(mine:FindFirstChild("Info"), "Activated"))
				h.UIShim.advance(0.5)
				if bought ~= 1 or not h.UI.isOpen("Starter") then
					error('starterStack: the "i" does not open the window')
				end
				h.UI.close("Starter")
				h.UIShim.advance(1)
			end,
		},
		{
			"StarterStackStill",
			function()
				setUp(true)
				check(true)
				reduced(true)
				h.UIShim.advance(1)
				local list = colours()
				h.UIShim.advance(1.5)
				local count = moved(list)
				reduced(false)
				if #list == 0 or count > 0 then
					error(`starterStack: {count} of {#list} rainbows move with Reduced Motion`)
				end
			end,
		},
		{
			"StarterStackHidden",
			function()
				setUp(true)
				hud("SideButtons").setAside(true)
				h.UIShim.advance(1)
				local found = player.PlayerGui:FindFirstChild("StarterStack", true)
				local list = colours()
				h.UIShim.advance(1.5)
				local count, shows = moved(list), found and shownIn(found)
				hud("SideButtons").setAside(false)
				if shows then
					error("starterStack: the pile shows in a wash")
				end
				if count > 0 then
					error(`starterStack: {count} rainbows move while hidden`)
				end
				h.UIShim.advance(1)
				check(true)
			end,
		},
		{
			"StarterStackAlone",
			function()
				setUp(false)
				check(false)
			end,
		},
		{
			"StarterStackTv",
			function()
				setUp(true)
				local tv = game:GetService("GuiService").ViewportDisplaySize
					== Enum.DisplaySize.Large
				if not tv or game:GetService("UserInputService").TouchEnabled then
					return -- the other sizes' own scenes cover them
				end
				h.flag("comfortSettings", true) -- the TV's margins
				touch(true)
				local ok, why = pcall(function()
					local mine = check(true)
					local at, spot = box(mine), box(hud("SideButtons").find("CoinBoost"))
					if mine.Parent.Name ~= "Offers" or spot[1] - at[3] > 40 then
						error(
							`starterStack: on a TV the pile ends at {at[3]}, the 2x money starts at {spot[1]}`
						)
					end
				end)
				if not ok then
					touch(false)
					error(why, 0)
				end
			end,
		},
	},
	close = function()
		if game:GetService("GuiService").ViewportDisplaySize == Enum.DisplaySize.Large then
			game:GetService("UserInputService").TouchEnabled = false
			h.flag("comfortSettings", false)
		end
		h.UI.setSideNote("Starter", nil)
		h.UI.setCoinBoost(nil)
		h.flag("starterStack", false)
		local side = hud("SideButtons")
		side.setLook("CoinBoost", "ShopCoins2x", "", "")
		local button = side.find("CoinBoost")
		if button then
			button:SetAttribute("Says", nil)
		end
	end,
}
