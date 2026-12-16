--!strict
-- BuildArrowRules (issue 3356, Derek 2026-12-16): when the yellow goal arrow (UI/GuideArrow) follows builds. Pure, so
-- the spec reads it; GuideController asks it every check.
--
-- Switch goStarted: "when I click go on build the waiting chairs keeps showing arrow pointing to upgrade even tho I
-- started it (just because its not done yet) fix that". A build goal's Go arrow goes once its row is running, ready or
-- built, not only when the goal counts.
--
-- Switch readyArrow: "anytime an upgrade is done and ready have a arrow pointing to upgrades menu in top left and when
-- opened arrow pointing towards complete build". While a build waits for its Finish tap and no other arrow is up, the
-- arrow points at the HUD's Build button with no window open, and at the ready row's Finish button (switch rowFinish)
-- with the Build window open. Under any other window it waits. It opens and presses nothing.
local BuildArrowRules = {}

BuildArrowRules.STARTED_FLAG = "goStarted"
BuildArrowRules.READY_FLAG = "readyArrow"
BuildArrowRules.NEEDS_FLAG = "rowFinish" -- readyArrow points inside the window only at that switch's button

-- True when a guided build row in state `state` needs no more arrow: it is started.
function BuildArrowRules.guideDone(state: string?): boolean
	return state == "running" or state == "ready" or state == "done"
end

export type Where = string? -- "hud", "row" or nil

-- Where the ready arrow goes: "hud" (the Build button), "row" (the ready row's Finish button) or nil (none).
-- `ready`: a build waits for its tap; `buildOpen`: the Build window is open; `otherOpen`: another window is;
-- `free`: no other arrow (the tutorial's, a goal's Go) is up.
function BuildArrowRules.where(
	isOn: (string) -> boolean,
	ready: boolean,
	buildOpen: boolean,
	otherOpen: boolean,
	free: boolean
): Where
	if not (isOn(BuildArrowRules.READY_FLAG) and isOn(BuildArrowRules.NEEDS_FLAG)) then
		return nil
	end
	if not ready or not free then
		return nil
	end
	if buildOpen then
		return "row"
	end
	if otherOpen then
		return nil
	end
	return "hud"
end

return table.freeze(BuildArrowRules)
