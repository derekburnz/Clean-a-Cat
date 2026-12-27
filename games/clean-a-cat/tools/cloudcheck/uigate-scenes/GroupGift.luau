--!nocheck
-- GroupGift (issue 4748, switch groupGift; Derek 2026-12-27: "its jut a terribly ugly looking white box"): the group's
-- FREE gift on every screen, the card its tap opens, and the 2x coins clock a join starts. Each scene fails (a script
-- error, which the gate counts) when its piece is not on screen, when the old white card shows, when a tap is under
-- 44 px, or when a piece comes over what stands beside it.
--   GroupGift          the FREE gift, with the widest count of coins
--   GroupGiftCard      its card: three crates, 10 minutes of 2x coins and 150 coins
--   GroupGiftNotYet    the card after a join prompt closed with no join
--   GroupGiftNoBoost   the card with no 2x coins to give (the check in card is off): two rewards
--   BoostClock         the 2x coins time left under the coins, the goal card under it
--   BoostClockOff      the same with the switch off: no clock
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

local function piece(name)
	return player.PlayerGui:FindFirstChild(name, true)
end

local function apart(what, a, name, b)
	local p, s, q, t = a.AbsolutePosition, a.AbsoluteSize, b.AbsolutePosition, b.AbsoluteSize
	if p.X < q.X + t.X and q.X < p.X + s.X and p.Y < q.Y + t.Y and q.Y < p.Y + s.Y then
		error(`groupGift: {what} is over {name}`)
	end
end

local function setUp()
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
			"offerBeside",
			"giftStand",
			"pets",
			"giftCrate",
			"cratePics",
			"groupVerify",
			"joinPromptCheck",
			"checkinCard",
			"checkinPlus",
			"windowFit",
			"windowCentre",
			"tapOutClose",
			"groupAsk",
			"groupCrates",
			"groupGift",
		}
	do
		h.flag(name, true)
	end
	local GuideRules, GuideViewRules = shared("GuideRules"), shared("GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
	h.UI.setCoins(999999)
	h.UI.setCoinBoost({
		key = "DoubleCoins",
		icon = "ShopCoins2x",
		price = 5,
		caption = "5 Robux",
		says = "2x Coins for 5 Robux",
	})
end

local function gift()
	setUp()
	h.UI.setGroupTile({ boost = true, crates = 3, gift = true })
	h.UIShim.advance(2.5)
end

local function taps(where)
	for _, button in where:GetDescendants() do
		if
			button:IsA("GuiButton")
			and button.Visible
			and math.min(button.AbsoluteSize.X, button.AbsoluteSize.Y) < TAP
		then
			error(`groupGift: {button.Name} is under {TAP} px`)
		end
	end
end

local function card(note)
	gift()
	local GroupGiftRules, LiveFlags = shared("GroupGiftRules"), shared("LiveFlags")
	h.UI.setGroupGift(GroupGiftRules.rewards(3, 150, LiveFlags.isOn))
	h.UI.groupGiftNote(note)
	h.UI.open(GroupGiftRules.WINDOW)
	h.UIShim.advance(0.6)
	local layer = piece("Root"):FindFirstChild(GroupGiftRules.WINDOW)
	local claim = layer:FindFirstChild("Claim", true)
	local panel = layer:FindFirstChild("Panel", true)
	if claim == nil or panel == nil then
		error("groupGift: the card has no Claim")
	end
	local foot = panel.AbsolutePosition.Y + panel.AbsoluteSize.Y
	if
		claim.AbsolutePosition.Y >= foot
		or claim.AbsolutePosition.Y + claim.AbsoluteSize.Y <= foot
	then
		error("groupGift: the Claim does not hang over the card's bottom edge")
	end
end

local function clock(on)
	setUp()
	h.UI.setGroupTile(nil)
	h.flag("groupGift", on)
	player:SetAttribute("LuckyUntil", workspace:GetServerTimeNow() + 581)
	h.UIShim.advance(1.2)
	on = shared("LiveFlags").isOn("groupGift") -- a dev size holds every switch on
	local shown = hud("BoostClock").piece()
	if (shown ~= nil) ~= on then
		error(`groupGift: the 2x coins clock shows: {shown ~= nil}`)
	end
	if shown then
		apart("the clock", shown, "the coins", piece("Coins"))
		local goal = hud("QuestTracker").box()
		if goal == nil then
			error("groupGift: no goal card to keep clear of")
		end
		apart("the clock", shown, "the goal card", goal)
	end
end

return {
	scenes = {
		{
			"GroupGift",
			function()
				gift()
				local tile = hud("GroupTile").box()
				if tile == nil or tile.Name ~= "GroupGiftTile" or piece("GroupTile").Visible then
					error("groupGift: the FREE gift is not on screen alone")
				end
				taps(tile)
				local goal = hud("QuestTracker").box()
				if goal then
					apart("the gift", tile, "the goal card", goal)
				end
			end,
		},
		{
			"GroupGiftCard",
			function()
				card(nil)
			end,
		},
		{
			"GroupGiftNotYet",
			function()
				card("notYet")
			end,
		},
		{
			"GroupGiftNoBoost",
			function()
				h.UI.closeAll()
				setUp()
				h.flag("checkinCard", false)
				local GroupGiftRules, LiveFlags = shared("GroupGiftRules"), shared("LiveFlags")
				h.UI.setGroupGift(GroupGiftRules.rewards(1, 150, LiveFlags.isOn))
				h.UI.groupGiftNote(nil)
				h.UI.open(GroupGiftRules.WINDOW)
				h.UIShim.advance(0.6)
			end,
		},
		{
			"BoostClock",
			function()
				h.UI.closeAll()
				h.flag("checkinCard", true)
				clock(true)
			end,
		},
		{
			"BoostClockOff",
			function()
				clock(false)
			end,
		},
	},
	close = function()
		h.UI.setGroupTile(nil)
		h.UI.setCoinBoost(nil)
		h.UI.groupGiftNote(nil)
		player:SetAttribute("LuckyUntil", nil)
		local side = hud("SideButtons")
		side.setLook("CoinBoost", "ShopCoins2x", "", "")
		local button = side.find("CoinBoost")
		if button then
			button:SetAttribute("Says", nil)
		end
	end,
}
