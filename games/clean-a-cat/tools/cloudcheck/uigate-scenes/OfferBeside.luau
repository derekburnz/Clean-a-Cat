--!nocheck
-- OfferBeside (issue 4579, switch offerBeside; Derek 2026-12-25: "Move where the starter cat shows to just be to the left
-- of the 2 times money. Where it is in the space where players put their thumbs to move the camera. Same with moving the
-- pop-up before it to join the group"). On a touch screen the Starter Pack button and the Join group tile stand left of
-- the 2x money button. Each scene fails (a script error, which the gate counts) when the offer is not there, comes over
-- the 2x money, the quick menu, the goal card or the play gift timer's place, reaches the lower half of the screen, has a
-- tap under 44 px, or when two names of the quick menu's line run into each other (a Galaxy A06 at the largest text). On a computer and a TV the pack's ad stays under the goal card.
--   OfferBesideStarter   the Starter Pack, with the widest count of coins
--   OfferBesideGroup     the group tile, with the coins of a first session
--   OfferBesideGroupRich the group tile with the widest count of coins: the least room there is
--   OfferBesideNoBoost   the Starter Pack beside the coin pill itself, once every coin pass is bought
local h = ...

local HUD = "StarterPlayer.StarterPlayerScripts.Client.UI.HUD."
local player = game:GetService("Players").LocalPlayer
local RIM = 2

local function hud(name)
	return h.UIShim.require(HUD .. name)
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
	local b = { at.X, at.Y, at.X + size.X, at.Y + size.Y }
	for _, label in piece:GetDescendants() do
		if label:IsA("TextLabel") and label.Text ~= "" and shownIn(label) then
			local a, s = label.AbsolutePosition, label.AbsoluteSize
			b[1], b[2] = math.min(b[1], a.X - RIM), math.min(b[2], a.Y - RIM)
			b[3], b[4] = math.max(b[3], a.X + s.X + RIM), math.max(b[4], a.Y + s.Y + RIM)
		end
	end
	return b
end

local function say(b)
	return string.format("(%.0f %.0f %.0f %.0f)", b[1], b[2], b[3], b[4])
end

local function apart(what, a, name, b)
	if a[1] < b[3] and b[1] < a[3] and a[2] < b[4] and b[2] < a[4] then
		error(`offerBeside: {what} {say(a)} is over {name} {say(b)}`)
	end
end

local function namesApart(what, menu)
	local names = {}
	for _, label in menu:GetDescendants() do
		if label:IsA("TextLabel") and label.Text:match("^%a%a%a") and shownIn(label) then
			local middle = label.AbsolutePosition.X + label.AbsoluteSize.X / 2
			local half = label.TextBounds.X / 2
			local y = label.AbsolutePosition.Y
			table.insert(
				names,
				{ label.Text, { middle - half, y, middle + half, y + label.AbsoluteSize.Y } }
			)
		end
	end
	if #names < 2 then
		error(`offerBeside: {what}: the quick menu has no names`)
	end
	for i, one in names do
		for k = i + 1, #names do
			if one[1] ~= names[k][1] then -- TextInk's plug letters are the same word again
				apart(`{what}: the name {one[1]}`, one[2], names[k][1], names[k][2])
			end
		end
	end
end

local function setUp(coins, boost)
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
			"starterTile",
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
			"boostBuyNow",
			"boostBeside",
			"groupAsk",
			"groupCrates",
			"offerBeside",
		}
	do
		h.flag(name, true)
	end
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
	h.UI.setCoins(coins)
	h.UI.setCoinBoost(if boost
		then {
			key = "DoubleCoins",
			icon = "ShopCoins2x",
			price = 5,
			caption = "5 Robux",
			says = "2x Coins for 5 Robux",
		}
		else nil)
end

local function check(what, group, boost)
	h.UIShim.advance(2.5)
	local touch = game:GetService("UserInputService").TouchEnabled
	if not touch then
		local offer = if group then hud("GroupTile").box() else hud("StarterAd").shown()
		if not offer then
			error(`offerBeside: {what}: a screen with no touch lost its offer`)
		end
		return
	end
	-- (starterStack, issue 4747) the pile in place of the pack's button
	local offer = if group
		then hud("GroupTile").box()
		else hud("StarterStack").card() or hud("SideButtons").find("Starter")
	if offer == nil or not shownIn(offer) or offer.Parent.Name ~= "Offers" then
		error(`offerBeside: {what}: the offer is not on screen`)
	end
	local mine = box(offer)
	local stand = if boost
		then hud("SideButtons").find("CoinBoost")
		else player.PlayerGui:FindFirstChild("Coins", true)
	if stand == nil or not shownIn(stand) then
		error(`offerBeside: {what}: nothing to stand beside`)
	end
	local other = box(stand)
	-- with no 2x money the offer stands left of the goal card where that starts further left than the coins: it is taller
	-- than the room above the card (coinsBare, issue 4756, made the coins narrower than the card); a small one
	-- (offerSmall, issue 5134) ends above the card and stands beside the coins themselves
	local goal = hud("QuestTracker").box()
	local from = if goal
			and not boost
			and mine[4] > box(goal)[2]
		then math.min(other[1], box(goal)[1])
		else other[1]
	local gap = from - mine[3]
	local menu = player.PlayerGui:FindFirstChild("SideButtons", true)
	local under = 0
	for _, button in menu:GetDescendants() do
		if button:IsA("GuiButton") and shownIn(button) then
			local b = box(button)
			apart(what, mine, button.Name, b)
			under = math.max(under, b[4])
		end
	end
	namesApart(what, menu)
	-- beside it, or (a Galaxy A06 with no room there) just under the menu's one line
	if mine[2] < other[4] and (gap < 4 or gap > 40) then
		error(string.format("offerBeside: %s: %.1f px from what it stands beside", what, gap))
	elseif mine[2] >= other[4] and mine[2] > under + 20 then
		error(`offerBeside: {what}: too low {say(mine)}`)
	end
	apart(what, mine, "the 2x money", other)
	local card = hud("QuestTracker").box()
	if card then
		apart(what, mine, "the goal card", box(card))
	end
	local camera = workspace.CurrentCamera.ViewportSize
	-- the play gift timer stands in the top bar's row, at the top middle
	apart(what, mine, "the play gift timer", { camera.X / 2 - 60, -60, camera.X / 2 + 60, 0 })
	local area = camera.Y - game:GetService("GuiService"):GetGuiInset().Y
	if mine[4] > area * 0.7 then
		error(`offerBeside: {what}: it reaches the thumb's space {say(mine)}`)
	end
	for _, button in offer:GetDescendants() do
		if
			button:IsA("GuiButton")
			and math.min(button.AbsoluteSize.X, button.AbsoluteSize.Y) < 44
		then
			error(`offerBeside: {what}: {button.Name} is under 44 px`)
		end
	end
	if math.min(offer.AbsoluteSize.X, offer.AbsoluteSize.Y) < 44 then
		error(`offerBeside: {what}: the tap is under 44 px`)
	end
end

local function group(coins)
	setUp(coins, true)
	h.UI.setGroupTile({ boost = true, crates = 3 })
	check("the group tile", true, true)
end

return {
	scenes = {
		{
			"OfferBesideStarter",
			function()
				setUp(999999, true)
				check("the Starter Pack", false, true)
			end,
		},
		{
			"OfferBesideGroup",
			function()
				group(450)
			end,
		},
		{
			"OfferBesideGroupRich",
			function()
				group(999999)
			end,
		},
		{
			"OfferBesideNoBoost",
			function()
				h.UI.setGroupTile(nil)
				setUp(999999, false)
				check("the Starter Pack", false, false)
			end,
		},
	},
	close = function()
		h.UI.setGroupTile(nil)
		h.UI.setCoinBoost(nil)
		local side = hud("SideButtons")
		side.setLook("CoinBoost", "ShopCoins2x", "", "")
		local button = side.find("CoinBoost")
		if button then
			button:SetAttribute("Says", nil)
		end
	end,
}
