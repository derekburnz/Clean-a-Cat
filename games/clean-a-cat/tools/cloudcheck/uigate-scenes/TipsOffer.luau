--!nocheck
-- TipsOffer (issue 5194, switch tipsOffer): the "Turn off tips?" card, with the real TipsOfferController, SettingsController
-- and BubbleController's switch. A miss is a script error, which the gate counts.
--   TipsOffer         the card as a player sees it, over the HUD
--   TipsOfferTap      one tap on its button: tips off at once, sent to be saved, the card gone, answered yes, a guide hand
--                     hidden; the Settings row turns them back on
--   TipsOfferClose    the X: tips stay on and nothing is saved
--   TipsOfferSettings the Settings window with the row named Tips
local h = ...

local UIShim = h.UIShim
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local Hints = UIShim.require(CLIENT .. "UI.Hints")
local SettingsCard = UIShim.require(CLIENT .. "UI.Settings")
local Remotes = UIShim.require(SHARED .. "Remotes")
local SettingsRules = UIShim.require(SHARED .. "SettingsRules")
local TipsOfferRules = UIShim.require(SHARED .. "TipsOfferRules")
local storage = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer

local made = {}
local answers = {}

local function remotes()
	local folder = storage:FindFirstChild(Remotes.FolderName)
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = Remotes.FolderName
		folder.Parent = storage
		table.insert(made, folder)
	end
	for _, name in { "RequestTipsOfferSeen", "RequestSaveSettings", "PlayerSettings" } do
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
	controller.Init({
		AskController = {
			want = function(_, show)
				show()
				return true
			end,
			done = function(_, answer)
				table.insert(answers, answer)
			end,
			drop = function() end,
			skip = function() end,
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
		player:SetAttribute(TipsOfferRules.ATTRIBUTE, nil)
		Hints.set(true)
		h.UI.showSettings(SettingsRules.defaults())
		for _, remote in made do
			remote:Destroy()
		end
		table.clear(made)
	end,
}
