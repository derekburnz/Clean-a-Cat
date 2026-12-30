--!nocheck
-- TipsOffer (issue 5194, switch tipsOffer): the "Turn off tips?" card, with the real TipsOfferController, SettingsController
-- and BubbleController's switch. A miss is a script error, which the gate counts.
--   TipsOffer         the card as a player sees it, over the HUD
--   TipsOfferTap      one tap on its button: tips off at once, sent to be saved, the card gone, answered yes, a guide hand
--                     hidden; the Settings row turns them back on
--   TipsOfferClose    the X: tips stay on and nothing is saved
--   TipsOfferOnward   the real ask line and a player who goes straight from cat to cat (walking on, the next cat in their
--                     arms): the line alone never shows it; as a result card closes it comes, but not with a cat in the
--                     tub or a window open; a wash hides it and it is back after
--   TipsOfferDrop     with a cat in the arms the Drop button never lies on the card, and is back once the card goes; a card
--                     the next cat took away at once is not reported as seen and comes again
--   TipsOfferSettings the Settings window with the row named Tips
local h = ...

local UIShim = h.UIShim
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local Hints = UIShim.require(CLIENT .. "UI.Hints")
local SettingsCard = UIShim.require(CLIENT .. "UI.Settings")
local Remotes = UIShim.require(SHARED .. "Remotes")
local SettingsRules = UIShim.require(SHARED .. "SettingsRules")
local CarryRules = UIShim.require(SHARED .. "CarryRules")
local PopupHoldRules = UIShim.require(SHARED .. "PopupHoldRules")
local GuideRules = UIShim.require(SHARED .. "GuideRules")
local GuideViewRules = UIShim.require(SHARED .. "GuideViewRules")
local TipsOfferRules = UIShim.require(SHARED .. "TipsOfferRules")
local storage = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer

local made = {}
local answers = {}
local turn = 0 -- the offer() running now: a controller of an earlier scene gets no turn
local again = nil -- the show() of a card that asked for a second turn

local function remotes()
	local folder = storage:FindFirstChild(Remotes.FolderName)
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = Remotes.FolderName
		folder.Parent = storage
		table.insert(made, folder)
	end
	for _, name in { "RequestTipsOfferSeen", "RequestSaveSettings", "PlayerSettings", "ReportAsk" } do
		if folder:FindFirstChild(name) == nil then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
			table.insert(made, remote)
		end
	end
end

local function fresh(name)
	local first = UIShim.world.find(CLIENT .. `Controllers.{name}`)
	local copy = first:Clone()
	copy.Parent = first.Parent
	local controller = UIShim.world.require(copy)
	copy.Parent = nil
	return controller
end

local function setup()
	remotes()
	table.clear(answers)
	for _, name in TipsOfferRules.NEEDS do
		h.flag(name, true)
	end
	for _, name in { "calmCards", "bubblePics", "askGoes", "sudsQuickTip" } do
		h.flag(name, true)
	end
	h.allButtons(true)
	h.hud(true)
	h.UI.closeAll()
	h.UI.setWashStage(nil)
	h.UI.setCoins(1240)
	Hints.set(true)
	h.UI.showSettings(SettingsRules.defaults())
	player:SetAttribute(TipsOfferRules.ATTRIBUTE, nil)
end

local function offer()
	local settings = fresh("SettingsController")
	settings.Init({})
	settings.Start()
	local controller = fresh("TipsOfferController")
	turn += 1
	again = nil
	local mine, first = turn, true
	controller.Init({
		AskController = {
			want = function(_, show)
				if mine ~= turn then
					return false
				end
				if first then
					first = false
					show()
				else
					again = show
				end
				return true
			end,
			done = function(_, answer)
				if mine == turn then
					table.insert(answers, answer)
				end
			end,
			drop = function() end,
			skip = function() end,
		},
		RecapController = {
			closed = { Connect = function() end },
		},
	})
	controller.Start()
	if h.UI.bubbleShown() then
		error("tipsOffer: the card came before it was due", 0)
	end
	player:SetAttribute(TipsOfferRules.ATTRIBUTE, true)
	UIShim.advance(0.5)
	if not h.UI.bubbleShown() then
		error("tipsOffer: no card when it is due", 0)
	end
end

-- A cat in the arms and the main quest card up, as in Studio: on a phone that sends the card to the bottom, on Drop.
local function carrying()
	setup()
	for _, name in { "questTracker", "guideQuest", "goalCardPanel", "likeOneX" } do
		h.flag(name, true)
	end
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
	h.UI.setDrop(true)
	UIShim.advance(0.5)
end

local function tap(name)
	local card = player.PlayerGui:FindFirstChild("SudsBubble", true)
	UIShim.fire(UIShim.eventOf(card[name], "Activated"))
	UIShim.advance(0.5)
	if h.UI.bubbleShown() then
		error(`tipsOffer: the card is still up after {name}`, 0)
	end
end

local function want(what, got, wanted)
	if got ~= wanted then
		error(`tipsOffer: {what}: {tostring(got)}, not {tostring(wanted)}`, 0)
	end
end

return {
	scenes = {
		{
			"TipsOffer",
			function()
				setup()
				offer()
			end,
		},
		{
			"TipsOfferTap",
			function()
				setup()
				local hand = Instance.new("ScreenGui")
				hand.Name = "TipsOfferHand"
				hand.Parent = player.PlayerGui
				Hints.mark(hand)
				offer()
				want("a hand before the tap", hand.Enabled, true)
				tap("Go")
				want("a hand after the tap", hand.Enabled, false)
				want("tips after the tap", Hints.shown(), false)
				want("the answers", table.concat(answers, ","), "yes")
				SettingsCard.set("hints", true) -- what a tap on the Settings row does
				want("a hand with Tips on again", hand.Enabled, true)
				hand:Destroy()
			end,
		},
		{
			"TipsOfferClose",
			function()
				setup()
				offer()
				tap("Close")
				want("tips after the X", Hints.shown(), true)
				want("the answers", table.concat(answers, ","), "no")
			end,
		},
		{
			"TipsOfferOnward",
			function()
				setup()
				h.flag("popupHold", true)
				local stage, closed = "waiting", nil
				local asks = fresh("AskController")
				asks.Init({
					ScrubController = {
						stage = function()
							return stage
						end,
						leaving = function()
							return false
						end,
						doneWaiting = function()
							return false
						end,
						doorWaiting = function()
							return false
						end,
					},
					CarryController = {
						fetchPending = function()
							return true
						end,
					},
				})
				asks.Start()
				local controller = fresh("TipsOfferController")
				controller.Init({
					AskController = asks,
					RecapController = {
						closed = {
							Connect = function(_, fn)
								closed = fn
							end,
						},
					},
				})
				controller.Start()
				player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.ARMS)
				player:SetAttribute(TipsOfferRules.ATTRIBUTE, true)
				UIShim.advance(30)
				want("the card from the line alone", h.UI.bubbleShown(), false)
				stage = "scrub"
				closed()
				UIShim.advance(TipsOfferRules.LOOK_SECONDS + 1)
				want("the card with a cat in the tub", h.UI.bubbleShown(), false)
				stage = "waiting"
				h.UI.open("Settings")
				closed()
				UIShim.advance(TipsOfferRules.LOOK_SECONDS + 1)
				want("the card over a window", h.UI.bubbleShown(), false)
				h.UI.closeAll()
				closed()
				UIShim.advance(1)
				want("the card after a result card", h.UI.bubbleShown(), true)
				local card = player.PlayerGui:FindFirstChild("SudsBubble", true)
				h.UI.setWashFocus(true)
				UIShim.advance(5)
				want("the card in the next wash", card.Visible, false)
				h.UI.setWashFocus(false)
				UIShim.advance(PopupHoldRules.AFTER_WASH + 1)
				want("the card after that wash", card.Visible, true)
				player:SetAttribute(CarryRules.ATTRIBUTE, nil)
				tap("Go")
				want("the offer again", asks.shown(), nil)
			end,
		},
		{
			"TipsOfferDrop",
			function()
				carrying()
				local drop = player.PlayerGui:FindFirstChild("DropBar").Drop
				want("Drop before the card", drop.Visible, true)
				local real, seen = Remotes.event, 0
				Remotes.event = function(name)
					if name == "RequestTipsOfferSeen" then
						return {
							FireServer = function()
								seen += 1
							end,
						}
					end
					return real(name)
				end
				local ok, err = pcall(function()
					offer()
					UIShim.advance(2)
					h.UI.hideBubble() -- the next cat lands in the tub
					UIShim.advance(0.5)
					want("seen after a card of 2 s", seen, 0)
					want("Drop once the card is gone", drop.Visible, true)
					want("a second turn asked for", again ~= nil, true)
					again()
					again = nil
					want("the card again", h.UI.bubbleShown(), true)
					UIShim.advance(TipsOfferRules.READ_SECONDS)
					h.UI.hideBubble()
					UIShim.advance(0.5)
					want("seen after a card that could be read", seen, 1)
					want("a third turn asked for", again, nil)
				end)
				Remotes.event = real
				if not ok then
					error(err, 0)
				end
				carrying()
				offer()
				local card = player.PlayerGui:FindFirstChild("SudsBubble", true)
				local a, b = drop.AbsolutePosition, card.AbsolutePosition
				local size, room = drop.AbsoluteSize, card.AbsoluteSize
				local over = a.X < b.X + room.X
					and b.X < a.X + size.X
					and a.Y < b.Y + room.Y
					and b.Y < a.Y + size.Y
				if workspace.CurrentCamera.ViewportSize.Y < 400 then
					want("the card on Drop's place, so this scene checks something", over, true)
				end
				want("Drop with the card over its place", drop.Visible, not over)
				-- the card is left up for the picture
			end,
		},
		{
			"TipsOfferSettings",
			function()
				setup()
				h.UI.open("Settings")
			end,
		},
	},
	close = function()
		if #made == 0 then
			return
		end
		h.UI.hideBubble()
		h.UI.setDrop(false)
		h.UI.setGuide(nil)
		player:SetAttribute(TipsOfferRules.ATTRIBUTE, nil)
		player:SetAttribute(CarryRules.ATTRIBUTE, nil)
		h.UI.setWashFocus(false)
		Hints.set(true)
		h.UI.showSettings(SettingsRules.defaults())
		for _, remote in made do
			remote:Destroy()
		end
		table.clear(made)
	end,
}
