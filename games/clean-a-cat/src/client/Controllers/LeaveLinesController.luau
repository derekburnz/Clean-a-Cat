--!strict
-- LeaveLinesController: feeds UI/LeaveLines (issue 726, switch leaveLines). While Roblox's menu is open
-- (GuiService.MenuIsOpen: the escape menu and its "leave the game?" screen) it shows LeaveLineRules' two lines, each
-- built from what is true for this player right now: the check in card's days (the top line, about the tip jar, went
-- with the jar in issue 2311). Client only; it asks the server nothing.
-- (pauseSummary, issue 2539) With that switch on it feeds UI/PauseSummary instead: the full screen summary with
-- PauseSummaryRules' rows. It hides the moment Escape (or a gamepad's B or Start) is pressed, before Roblox's close
-- animation ends, and again on MenuClosed; if the menu is still open after KEY_HIDE_SECONDS it shows again.
-- (leaveSell, issue 3299) With that switch on too, UI/LeaveSell's two big hooks (LeaveSellRules) take the cards' place.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local HelperViewRules = require(Shared:WaitForChild("HelperViewRules"))
local LeaveLineRules = require(Shared:WaitForChild("LeaveLineRules"))
local LeaveSellRules = require(Shared:WaitForChild("LeaveSellRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PauseSummaryRules = require(Shared:WaitForChild("PauseSummaryRules"))
local Wallet = require(Shared:WaitForChild("Wallet"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local LeaveLinesController = {}

local player = Players.LocalPlayer
-- (leaveScreen, issue 1569) the coins this visit added (each rise of the coin count; a buy earns nothing)
local visit = 0
local lastCoins: number? = nil
local windows: any = nil -- WindowController (pauseSummary)
local quests: any = nil -- QuestController (pauseSummary)
local hiddenUntil = 0 -- (pauseSummary) os.clock() until which a close key keeps the summary hidden
local openedAt = 0 -- (pauseSummary) os.clock() of the last MenuOpened: the key that opened the menu does not hide it
local OPEN_KEY_SECONDS = 0.3
local CLOSE_KEYS: { [Enum.KeyCode]: boolean } = {
	[Enum.KeyCode.Escape] = true,
	[Enum.KeyCode.ButtonB] = true,
	[Enum.KeyCode.ButtonStart] = true,
}

local function number(raw: unknown): number?
	return if type(raw) == "number" and raw == raw then raw else nil
end

-- (pauseSummary) What PauseSummaryRules needs, from the check in state and the window and quest controllers.
local function summaryInput(state: LeaveLineRules.State): PauseSummaryRules.Input
	local list: { PauseSummaryRules.Quest }? = nil
	local open = if quests then quests.entries() else nil
	if type(open) == "table" then
		local out: { PauseSummaryRules.Quest } = {}
		for _, e in open :: { any } do
			table.insert(out, {
				id = tostring(e.id),
				text = tostring(e.text),
				goal = number(e.goal) or 0,
				progress = number(e.progress) or 0,
				done = e.done == true,
			})
		end
		list = out
	end
	-- (helperAway, issue 2785) the hired helpers' levels, from the server's WorkerLevel_<id> attributes
	local levels: { number } = {}
	for _, id in WorkerRules.IDS do
		local level = number(player:GetAttribute(HelperViewRules.LEVEL_PREFIX .. id))
		if level ~= nil then
			table.insert(levels, level)
		end
	end
	return {
		windowCats = if windows then number(windows.count()) or 0 else 0,
		checkin = state.checkin,
		ready = state.ready,
		days = state.days,
		plus = state.plus,
		best = state.best,
		week = state.week,
		quests = list,
		helperLevels = levels,
	}
end

local function refresh()
	local state: LeaveLineRules.State = {
		checkin = LiveFlags.isOn(CheckinRules.FLAG),
		ready = number(player:GetAttribute(CheckinRules.READY_ATTRIBUTE)),
		days = number(player:GetAttribute(CheckinRules.DAYS_ATTRIBUTE)) or 0,
		plus = CheckinRules.plusOn(LiveFlags.isOn),
		best = LiveFlags.isOn(CheckinRules.BEST_FLAG),
		week = number(player:GetAttribute(CheckinRules.WEEK_ATTRIBUTE)),
	}
	local open = GuiService.MenuIsOpen
	if LiveFlags.isOn(PauseSummaryRules.FLAG) then
		UI.showLeaveLines(false)
		if open and os.clock() >= hiddenUntil then
			local input = summaryInput(state)
			UI.setPauseSummary(
				LeaveLineRules.visitText(visit),
				PauseSummaryRules.rows(input, LiveFlags.isOn)
			)
			-- (leaveSell, issue 3299) the two big hooks take the cards' place while there is one to show
			local hooks = if LiveFlags.isOn(LeaveSellRules.FLAG)
				then LeaveSellRules.hooks({
					checkin = state.checkin,
					ready = state.ready,
					days = state.days,
					plus = state.plus,
					best = state.best,
					week = state.week,
					windowCats = input.windowCats,
					helperLevels = input.helperLevels,
				}, LiveFlags.isOn)
				else {}
			UI.setLeaveSell(if #hooks > 0 then hooks else nil)
			UI.showPauseSummary(true)
		else
			UI.setLeaveSell(nil)
			UI.showPauseSummary(false)
		end
		return
	end
	UI.setLeaveSell(nil)
	UI.showPauseSummary(false)
	UI.setLeaveLines(nil, LeaveLineRules.bottom(state))
	UI.setLeaveScreen(
		LiveFlags.isOn(LeaveLineRules.SCREEN_FLAG),
		LeaveLineRules.visitText(visit),
		nil
	)
	UI.showLeaveLines(LiveFlags.isOn(LeaveLineRules.FLAG) and open)
end

function LeaveLinesController.Init(controllers: { [string]: any })
	windows = controllers.WindowController
	quests = controllers.QuestController
end

function LeaveLinesController.Start()
	lastCoins = number(player:GetAttribute(Wallet.ATTRIBUTE))
	player:GetAttributeChangedSignal(Wallet.ATTRIBUTE):Connect(function()
		local now = number(player:GetAttribute(Wallet.ATTRIBUTE))
		local before = lastCoins
		if now ~= nil and before ~= nil then
			visit += LeaveLineRules.earned(before, now)
		end
		lastCoins = now
	end)
	GuiService.MenuOpened:Connect(function()
		hiddenUntil = 0
		openedAt = os.clock()
		refresh()
	end)
	GuiService.MenuClosed:Connect(refresh)
	GuiService:GetPropertyChangedSignal("MenuIsOpen"):Connect(refresh)
	-- (pauseSummary) Escape, B or Start closes Roblox's menu: hide at once instead of after its close animation.
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if
			not CLOSE_KEYS[input.KeyCode]
			or not GuiService.MenuIsOpen
			or os.clock() - openedAt < OPEN_KEY_SECONDS
		then
			return
		end
		if not LiveFlags.isOn(PauseSummaryRules.FLAG) then
			return
		end
		hiddenUntil = os.clock() + PauseSummaryRules.KEY_HIDE_SECONDS
		UI.setLeaveSell(nil)
		UI.showPauseSummary(false)
		task.delay(PauseSummaryRules.KEY_HIDE_SECONDS, refresh)
	end)
	player:GetAttributeChangedSignal(CheckinRules.READY_ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(CheckinRules.DAYS_ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(CheckinRules.WEEK_ATTRIBUTE):Connect(refresh)
	for _, flag in
		{
			LeaveLineRules.FLAG,
			CheckinRules.FLAG,
			CheckinRules.PLUS_FLAG,
			CheckinRules.BEST_FLAG,
			CheckinRules.RICH_FLAG,
			LeaveLineRules.SCREEN_FLAG,
			PauseSummaryRules.FLAG,
			LeaveSellRules.FLAG,
			LeaveSellRules.HALVES_FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refresh)
	end
	refresh()
end

return LeaveLinesController
