--!nocheck
-- TomorrowSoon (issue 5298, switch tomorrowSoon): the Tomorrow card in a new player's first minutes, with the real
-- TomorrowController and ask line. A miss is a script error, which the gate counts.
--   TomorrowSoonWhen  not with only Suds washed, not while a quest's arrow is up; a wash takes it away and, too soon to
--                     read, it comes again two minutes later; a read one goes by itself and never comes back
--   TomorrowSoon      the card as a player sees it: the Main Quest card up, a cat in the arms, Drop free under it
local h = ...

local UIShim = h.UIShim
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local CarryRules = UIShim.require(SHARED .. "CarryRules")
local CheckinRules = UIShim.require(SHARED .. "CheckinRules")
local GuideArrow = UIShim.require(CLIENT .. "UI.GuideArrow")
local GuideRules = UIShim.require(SHARED .. "GuideRules")
local GuideViewRules = UIShim.require(SHARED .. "GuideViewRules")
local Remotes = UIShim.require(SHARED .. "Remotes")
local ReturnGiftRules = UIShim.require(SHARED .. "ReturnGiftRules")
local SpaRules = UIShim.require(SHARED .. "SpaRules")
local StarterRules = UIShim.require(SHARED .. "StarterRules")
local TomorrowCard = UIShim.require(CLIENT .. "UI.TomorrowCard")
local storage = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer

local made = {}
local used = false
local stage, closed = "waiting", nil

local function fresh(name)
	local first = UIShim.world.find(CLIENT .. `Controllers.{name}`)
	local copy = first:Clone()
	copy.Parent = first.Parent
	local controller = UIShim.world.require(copy)
	copy.Parent = nil
	return controller
end

local function want(what, got, wanted)
	if got ~= wanted then
		error(`tomorrowSoon: {what}: {tostring(got)}, not {tostring(wanted)}`, 0)
	end
end

local function carry(on)
	player:SetAttribute(CarryRules.ATTRIBUTE, if on then CarryRules.ARMS else nil)
end

local function start(visits)
	used = true
	local folder = storage:FindFirstChild(Remotes.FolderName)
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = Remotes.FolderName
		folder.Parent = storage
		table.insert(made, folder)
	end
	if folder:FindFirstChild("ReportAsk") == nil then
		local remote = Instance.new("RemoteEvent")
		remote.Name = "ReportAsk"
		remote.Parent = folder
		table.insert(made, remote)
	end
	for _, name in
		{
			"returnGift",
			"pets",
			"askQueue",
			"askCalm",
			"popupHold",
			"checkinCard",
			"checkinPlus",
			"checkinBest",
			"dailyRich",
			"dayTwoSure",
			"tomorrowSoon",
			"questTracker",
			"guideQuest",
			"goalCardPanel",
			"dropButton",
		}
	do
		h.flag(name, true)
	end
	h.allButtons(true)
	h.hud(true)
	h.UI.closeAll()
	h.UI.setWashStage(nil)
	h.UI.setCoins(140)
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
	GuideArrow.clear()
	carry(false)
	player:SetAttribute(StarterRules.VISITS_ATTRIBUTE, visits)
	player:SetAttribute(CheckinRules.READY_ATTRIBUTE, 1)
	player:SetAttribute(CheckinRules.DAYS_ATTRIBUTE, 0)
	stage = "waiting"
	local scrub = {
		stage = function()
			return stage
		end,
	}
	for _, name in { "leaving", "doneWaiting", "doorWaiting" } do
		scrub[name] = function()
			return false
		end
	end
	local asks = fresh("AskController")
	asks.Init({ ScrubController = scrub })
	asks.Start()
	local controller = fresh("TomorrowController")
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
	task.spawn(controller.Start)
end

local END = SpaRules.TUTORIAL_ENDS_AT

return {
	scenes = {
		{
			"TomorrowSoonWhen",
			function()
				start(1)
				closed(true)
				UIShim.advance(END + 5, 1)
				want("the card with only Suds washed", TomorrowCard.isShown(), false)
				GuideArrow.point(h.UI.sideButton("Build"), "goal", {
					can = function()
						return true
					end,
					done = function()
						return false
					end,
				})
				closed(false)
				UIShim.advance(5)
				want("the quest's arrow", GuideArrow.isShown(), true)
				want("the card while a quest points", TomorrowCard.isShown(), false)
				carry(true)
				UIShim.advance(1)
				want("the card with the next cat in the arms", TomorrowCard.isShown(), true)
				stage = "scrub"
				carry(false)
				GuideArrow.clear()
				UIShim.advance(1)
				want("the card with a cat in the tub", TomorrowCard.isShown(), false)
				stage = "waiting"
				UIShim.advance(100, 1)
				want("the card again inside the line's two minutes", TomorrowCard.isShown(), false)
				UIShim.advance(25, 1)
				want("the card again after one too short to read", TomorrowCard.isShown(), true)
				UIShim.advance(ReturnGiftRules.CARD_SECONDS)
				want("the card after its time", TomorrowCard.isShown(), false)
				UIShim.advance(125, 1)
				want("the card a third time", TomorrowCard.isShown(), false)
			end,
		},
		{
			"TomorrowSoon",
			function()
				start(1)
				h.UI.setDrop(true)
				carry(true)
				closed(false)
				UIShim.advance(END, 1)
				UIShim.advance(2)
				want("the card", TomorrowCard.isShown(), true)
				local card = player.PlayerGui:FindFirstChild("TomorrowCard").Card
				want("its words", card.Words.Text, "FREE EPIC PET!")
				local drop = player.PlayerGui:FindFirstChild("DropBar").Drop
				want("Drop", drop.Visible, true)
				local foot = card.AbsolutePosition.Y + card.AbsoluteSize.Y
				want("Drop clear of the card", foot + 4 <= drop.AbsolutePosition.Y, true)
			end,
		},
	},
	close = function()
		if not used then
			return
		end
		used = false
		TomorrowCard.hide()
		GuideArrow.clear()
		h.UI.setDrop(false)
		h.UI.setGuide(nil)
		for _, name in
			{
				CarryRules.ATTRIBUTE,
				StarterRules.VISITS_ATTRIBUTE,
				CheckinRules.READY_ATTRIBUTE,
				CheckinRules.DAYS_ATTRIBUTE,
			}
		do
			player:SetAttribute(name, nil)
		end
		for _, remote in made do
			remote:Destroy()
		end
		table.clear(made)
	end,
}
