--!nocheck
-- AskGoes (issue 4875, switch askGoes): an ask in Suds's bubble that the player leaves alone goes by itself, and the
-- pointers that wait for it can come. The real ask controllers are started fresh in each step, with a stand-in for the
-- ask line that shows an ask at once and keeps its answer. Each scene fails (a script error, which the gate counts) on
-- a miss.
--   AskGoes        "Find us again!" and a player who stands still: with the switch off the card stays and the idle hand
--                  never comes (the bug); with it on the card goes after SECONDS as "closed", and the hand comes
--   AskGoesSeen    seconds in a wash or under a recap card do not count; the X is still a no; a card that takes the ask's
--                  place is left alone by the ask's clock
--   AskGoesOthers  the notification ask and the like ask go the same way
-- All run at one phone size: they stand still for minutes, and the answer is the same at every size. How the card looks
-- is FavouriteAskPlain and NotifyAskPlain in uigate-scenes.luau.
local h = ...

local UIShim = h.UIShim
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local GuideArrow = UIShim.require(CLIENT .. "UI.GuideArrow")
local Hints = UIShim.require(CLIENT .. "UI.Hints")
local StuckPointer = UIShim.require(CLIENT .. "UI.StuckPointer")
local Stuck = UIShim.require(CLIENT .. "Controllers.StuckPointerController")
local AskGoesRules = UIShim.require(SHARED .. "AskGoesRules")
local CarryRules = UIShim.require(SHARED .. "CarryRules")
local FavouriteAskRules = UIShim.require(SHARED .. "FavouriteAskRules")
local GuideRules = UIShim.require(SHARED .. "GuideRules")
local GuideViewRules = UIShim.require(SHARED .. "GuideViewRules")
local LikeAskRules = UIShim.require(SHARED .. "LikeAskRules")
local LiveFlags = UIShim.require(SHARED .. "LiveFlags")
local NotifyAskRules = UIShim.require(SHARED .. "NotifyAskRules")
local PopupHoldRules = UIShim.require(SHARED .. "PopupHoldRules")
local Remotes = UIShim.require(SHARED .. "Remotes")
local StuckRules = UIShim.require(SHARED .. "StuckRules")
local player = game:GetService("Players").LocalPlayer

local STAYS = AskGoesRules.SECONDS
local WIDTH = 844
local made = {} -- the remotes this file made: no server runs here
local answers = {}

local function here()
	return workspace.CurrentCamera.ViewportSize.X == WIDTH
end

-- The switch as a scene wants it, also where dev's switches are pinned on.
local function switch(on)
	game:GetService("ReplicatedStorage")
		:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. AskGoesRules.FLAG, on)
	if LiveFlags.isOn(AskGoesRules.FLAG) ~= on then
		error(`askGoes scene: the switch does not turn {on}`, 0)
	end
end

local function remotes()
	local storage = game:GetService("ReplicatedStorage")
	local folder = storage:FindFirstChild(Remotes.FolderName)
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = Remotes.FolderName
		folder.Parent = storage
		table.insert(made, folder)
	end
	for _, name in
		{ "RequestFavouriteAskSeen", "RequestNotifyAskSeen", "ReportOptIn", "RequestLikeAnswer" }
	do
		if folder:FindFirstChild(name) == nil then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
			table.insert(made, remote)
		end
	end
end

local ATTRIBUTES = { FavouriteAskRules.ATTRIBUTE, NotifyAskRules.ATTRIBUTE, LikeAskRules.ATTRIBUTE }

local function quiet()
	for _, name in ATTRIBUTES do
		player:SetAttribute(name, nil)
	end
	h.UI.hideBubble()
end

-- The ask of controller `name` comes due with `attribute` = `value`, and its card is up.
local function ask(name, attribute, value)
	quiet()
	table.clear(answers)
	local first = UIShim.world.find(CLIENT .. `Controllers.{name}`)
	local fresh = first:Clone()
	fresh.Parent = first.Parent
	local controller = UIShim.world.require(fresh)
	fresh.Parent = nil
	local washed = nil
	controller.Init({
		AskController = {
			on = function()
				return true
			end,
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
		GiftController = { favourite = function() end },
		GroupAskController = {
			sinceSeen = function()
				return nil
			end,
		},
		RecapController = {
			closed = {
				Connect = function(_, fn)
					washed = fn
				end,
			},
		},
	})
	task.spawn(controller.Start)
	player:SetAttribute(attribute, value)
	if washed then
		washed() -- (popsWait) the visit's first wash is over
	end
	UIShim.advance(0.5)
	if not h.UI.bubbleShown() then
		error(`askGoes scene: {name} shows no card`, 0)
	end
end

local function favourite()
	ask("FavouriteAskController", FavouriteAskRules.ATTRIBUTE, true)
end

local function up(what)
	if not h.UI.bubbleShown() then
		error(`askGoes: {what}: the card is gone`, 0)
	end
end

local function gone(what, answer)
	if h.UI.bubbleShown() then
		error(`askGoes: {what}: the card is still up`, 0)
	end
	if #answers ~= 1 or answers[1] ~= answer then
		error(`askGoes: {what}: answered {table.concat(answers, ", ")}, not {answer} once`, 0)
	end
end

local function setup()
	remotes()
	for _, name in
		{
			"sudsBubble",
			"favouriteAsk",
			"notifyAsk",
			"likeAsk",
			"popupHold",
			"stuckPointer",
			"stuckAfterWash",
		}
	do
		h.flag(name, true)
	end
	h.allButtons(true)
	h.hud(true)
	h.UI.closeAll()
	h.UI.setWashStage(nil)
	h.UI.setCoins(1000000)
	player:SetAttribute(CarryRules.ATTRIBUTE, nil)
end

-- A Main Quest whose HUD button is there for the idle hand.
local function goal()
	Hints.set(true)
	GuideArrow.point(nil)
	StuckPointer.build(player:WaitForChild("PlayerGui"), function() end)
	player:SetAttribute(GuideRules.READY_ATTRIBUTE, nil)
	UIShim.advance(1)
	for at = 1, 80 do
		player:SetAttribute(GuideRules.AT_ATTRIBUTE, at)
		local step = GuideRules.stepNow(at, LiveFlags.isOn)
		if step and Stuck.buttonFor(step.id) then
			h.UI.setGuide(GuideViewRules.line(at, 0, false, false))
			return
		end
	end
	error("askGoes scene: no goal with a button on the HUD", 0)
end

-- The player stands still for `seconds`, with the idle hand's own looks.
local function idle(seconds)
	for _ = 1, seconds do
		UIShim.advance(1, 0.5)
		Stuck.check()
	end
end

return {
	scenes = {
		{
			"AskGoes",
			function()
				if not here() then
					return
				end
				setup()
				goal()
				switch(false)
				favourite()
				idle(STAYS + StuckRules.IDLE_SECONDS + 15)
				up("the switch off")
				if StuckPointer.isShown() then
					error("askGoes scene: the idle hand came with the card up: nothing to fix", 0)
				end
				switch(true)
				favourite()
				idle(STAYS - 2)
				up("before its time")
				idle(4)
				gone("left alone", "closed")
				idle(StuckRules.IDLE_SECONDS + 2)
				if not StuckPointer.isShown() then
					error("askGoes: the card has gone and the idle hand does not come", 0)
				end
			end,
		},
		{
			"AskGoesSeen",
			function()
				if not here() then
					return
				end
				setup()
				switch(true)
				favourite()
				UIShim.advance(STAYS / 2)
				h.UI.setWashFocus(true)
				UIShim.advance(STAYS * 2)
				h.UI.setWashFocus(false)
				UIShim.advance(PopupHoldRules.AFTER_WASH + 1)
				up("back after a wash")
				h.recap(true)
				UIShim.advance(STAYS * 2)
				h.UI.closeAll()
				UIShim.advance(1)
				up("back from under a recap card")
				UIShim.advance(STAYS / 2)
				gone("seen for long enough", "closed")

				favourite()
				UIShim.advance(STAYS / 2)
				h.UI.hideBubble()
				h.UI.showBubble(table.clone(FavouriteAskRules.BUBBLE)) -- not an ask of ours: it has no clock
				UIShim.advance(STAYS + 5)
				up("another card in its place")
				h.UI.hideBubble()

				favourite()
				local card = player.PlayerGui:FindFirstChild("SudsBubble", true)
				UIShim.fire(UIShim.eventOf(card.Close, "Activated"))
				UIShim.advance(STAYS + 5)
				gone("its X tapped", "no")
			end,
		},
		{
			"AskGoesOthers",
			function()
				if not here() then
					return
				end
				setup()
				switch(true)
				-- Roblox would show this player its own prompt: the notification ask looks first
				UIShim.classMethods.CanPromptOptInAsync = {
					owners = { "ExperienceNotificationService" },
					fn = function()
						return true
					end,
				}
				for name, due in
					{
						NotifyAskController = { NotifyAskRules.ATTRIBUTE, true },
						LikeAskController = { LikeAskRules.ATTRIBUTE, "special" },
					}
				do
					ask(name, due[1], due[2])
					UIShim.advance(STAYS - 2)
					up(`{name} before its time`)
					UIShim.advance(4)
					gone(`{name} left alone`, "closed")
				end
			end,
		},
	},
	close = function()
		if #made == 0 then
			return
		end
		quiet()
		UIShim.classMethods.CanPromptOptInAsync = nil
		for _, remote in made do
			remote:Destroy()
		end
		table.clear(made)
		h.UI.setWashFocus(false)
		player:SetAttribute(GuideRules.AT_ATTRIBUTE, nil)
		StuckPointer.hide()
		h.UI.setGuide(nil)
	end,
}
