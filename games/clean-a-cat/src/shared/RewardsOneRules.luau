--!strict
-- RewardsOneRules (switch rewardsOne, issue 3529; Derek 2026-12-17: "the quests should be in the time reward slot and
-- the swap its spots but merge playgifts/dailygifts/advent calendar into one and use red exclamation marks to show
-- rewards ready"). With hudQuick on, the play gifts card, the daily check in and the advent calendar are tabs of one
-- Rewards window led by the daily check in (UI/init, UI/WindowTabs), opened from one round present in the top row at
-- Quests' old place; Quests stands in the left quick menu at Claim's old place (HUD/SideButtons). The button's red
-- "!" shows while any tab has a reward ready, and a tap opens the first tab that has one. Pure rules; client only.
local RewardsOneRules = {}

RewardsOneRules.FLAG = "rewardsOne"
RewardsOneRules.LEAD = "Checkin" -- the window the Rewards button opens and whose tab group holds the rest
RewardsOneRules.ICON = "Gift" -- the button's picture: a present, for every reward (the Daily tab keeps its calendar)
RewardsOneRules.QUESTS_ORDER = 5 -- Quests' place in the left quick menu: where the Claim button stood
RewardsOneRules.ROW = 2 -- the Rewards button's place in the top row: where Quests stood (Invite 0.9, CatPass 2.5)

-- The tabs, in their order in the window; a tap on the button opens the first of these with a reward ready.
RewardsOneRules.TABS = table.freeze({ "Checkin", "Advent", "PlayGifts", "Gift" }) :: { string }

-- True when the window `window` is one of the Rewards tabs.
function RewardsOneRules.isTab(window: string): boolean
	return table.find(RewardsOneRules.TABS, window) ~= nil
end

-- The button's red "!": true while any tab that may show has a reward ready. `ready` is each tab's own state.
function RewardsOneRules.lit(
	ready: { [string]: boolean },
	shown: (window: string) -> boolean
): boolean
	for _, window in RewardsOneRules.TABS do
		if ready[window] == true and shown(window) then
			return true
		end
	end
	return false
end

-- (switch dailyGoal, issue 4136; Derek 2026-12-23: "the open daily gift should take you to daily gift page not the
-- timed gifts page") While the Next goal is one whose Go opens a Rewards tab ("Claim a check in gift": Daily; "Open a
-- play gift": Play gifts), the button opens that tab, whatever else has a reward ready.
RewardsOneRules.GOAL_FLAG = "dailyGoal"

-- The tab the goal asks for: `window` is where the current goal's Go leads (GuideViewRules.go, nil for none). Nil
-- with the switch off (`on`) and for a window that is not a Rewards tab.
function RewardsOneRules.goalTab(window: string?, on: boolean): string?
	if on and window ~= nil and RewardsOneRules.isTab(window) then
		return window
	end
	return nil
end

-- The tab a tap on the button opens: the goal's own tab (`want`, goalTab) when it may show, else the first with a
-- reward ready that may show, else the daily check in.
function RewardsOneRules.pick(
	ready: { [string]: boolean },
	shown: (window: string) -> boolean,
	want: string?
): string
	if want ~= nil and RewardsOneRules.isTab(want) and shown(want) then
		return want
	end
	for _, window in RewardsOneRules.TABS do
		if ready[window] == true and shown(window) then
			return window
		end
	end
	return RewardsOneRules.LEAD
end

return RewardsOneRules
