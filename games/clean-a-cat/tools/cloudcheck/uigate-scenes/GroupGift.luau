--!nocheck
-- GroupGift (issue 4748, switch groupGift; Derek 2026-12-27: "its jut a terribly ugly looking white box"): the group's
-- FREE gift on every screen, the card its tap opens, and the 2x coins clock a join starts. Each scene fails (a script
-- error, which the gate counts) when its piece is not on screen, when the old white card shows, when a tap is under
-- 44 px, or when a piece comes over what stands beside it.
--   GroupGift          the FREE gift, with the widest count of coins
--   GroupGiftCard      its card: three crates, 10 minutes of 2x coins and 150 coins
--   GroupGiftNotYet    the card after a join prompt closed with no join
--   GroupGiftTwoTaps   Claim tapped twice with the real controllers: one join prompt, and once it closes with no join the
--                      card says so (the second tap left it on "Checking..."); a tap after that opens the prompt again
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

-- The real Claim: GroupAskController and GiftController, with Roblox's join prompt open for `PROMPT` seconds, then
-- closed with no join.
local PROMPT = 1.5
local wired = false

-- The controllers wait for their remotes, which only a server makes. They go with the scene.
local made = {}
local function remotes(names)
	local storage = game:GetService("ReplicatedStorage")
	local folderName = shared("Remotes").FolderName
	local folder = storage:FindFirstChild(folderName)
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = folderName
		folder.Parent = storage
		table.insert(made, folder)
	end
	for _, name in names do
		if folder:FindFirstChild(name) == nil then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
			table.insert(made, remote)
		end
	end
end

local function twoTaps()
	card(nil)
	local prompts = 0
	h.UIShim.classMethods.PromptJoinAsync = {
		owners = { "GroupService" },
		fn = function()
			prompts += 1
			task.wait(PROMPT)
			return Enum.GroupMembershipStatus.None
		end,
	}
	remotes({ shared("GroupAskRules").REMOTE, shared("GiftRules").VERIFY_REMOTE })
	if not wired then
		wired = true
		local CONTROLLERS = "StarterPlayer.StarterPlayerScripts.Client.Controllers."
		local Ask = h.UIShim.require(CONTROLLERS .. "GroupAskController")
		Ask.Init({ GiftController = h.UIShim.require(CONTROLLERS .. "GiftController") })
		Ask.Start()
	end
	card(nil) -- the controller took the offer down: this stand-in player is not due one
	local GroupGiftRules = shared("GroupGiftRules")
	local layer = piece("Root"):FindFirstChild(GroupGiftRules.WINDOW)
	local function tap()
		h.UIShim.fire(h.UIShim.eventOf(layer:FindFirstChild("Claim", true), "Activated"))
	end
	local function expect(note, count, when)
		local seen = false
		for _, label in layer:GetDescendants() do
			seen = seen or label:IsA("TextLabel") and label.Text == GroupGiftRules.NOTES[note]
		end
		if not seen or prompts ~= count then
			error(`groupGift: {when}, "{note}" shows: {seen}, prompts opened: {prompts} of {count}`)
		end
	end
	tap()
	h.UIShim.advance(0.2)
	tap()
	h.UIShim.advance(0.2)
	expect("checking", 1, "after two taps")
	h.UIShim.advance(PROMPT + 0.3)
	expect("notYet", 1, "after the prompt closed")
	tap()
	h.UIShim.advance(0.2)
	expect("checking", 2, "after a tap once it closed")
	h.UIShim.advance(PROMPT + 0.3)
	expect("notYet", 2, "after the second prompt closed")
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
			"GroupGiftTwoTaps",
			twoTaps,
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
		for _, thing in made do
			thing:Destroy()
		end
		table.clear(made)
		h.UIShim.classMethods.PromptJoinAsync = nil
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
