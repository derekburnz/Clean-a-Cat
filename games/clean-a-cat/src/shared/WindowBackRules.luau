--!strict
-- WindowBackRules (switch windowBack, issue 2733): which window a child window goes back to when its X (or a
-- gamepad's B) closes it. Without it every UI.open closes all others, so a window opened from inside another dropped
-- the player out of the menu they were using. A child keeps the first of its parents that is open as it opens; a tap
-- on the dim outside still closes everything. Read by UI/init (UI.open). Pure, so the spec can check it.
local WindowBackRules = {}

WindowBackRules.FLAG = "windowBack"
-- Switch tapOutBack (issue 4140, Derek 2026-12-23: "if someone clicks off a menu inside store menu (instead of x
-- clicks off screen) it should go back one screen to store like x does"): a tap on the dim outside a child window
-- goes back one step too, as its X and a gamepad's B do, instead of closing everything. A tap outside a window
-- with no parent open still closes it. UI/Window marks the tap, UI/init counts it, and the Shop's info card closes
-- on a tap on its own dim.
WindowBackRules.DIM_FLAG = "tapOutBack"

-- seconds after a press of a window's X in which its close counts as that X (UI/Window marks the press)
WindowBackRules.X_WINDOW = 0.5

-- child window -> the windows it is opened from by their own buttons, in order of preference. Crate odds from Quests,
-- Daily and the CatPass already come back through their controllers, so the Crate lists only the Crates window and
-- the Shop (issue 2771: the Shop's crate cards and their "i"; the Shop is hidden by then when the CatPass opens one).
WindowBackRules.PARENTS = {
	CrateShelf = { "Pets" }, -- Pets > Crates
	Crate = { "CrateShelf", "Shop" }, -- Crates > a crate's odds; Shop > a crate's card or "i" (issue 2771)
	CatPass = { "Shop" }, -- Shop > the CatPass card (issue 2771)
	Starter = { "Shop" }, -- Shop > the Starter Pack card (issue 2771)
	Feedback = { "Settings" }, -- Settings > Send feedback
	HelperLook = { "Helpers" }, -- Helpers > a helper's look
	Rename = { "Helpers" }, -- Helpers > Rename
	Pets = { "Helpers" }, -- Helpers > a helper's pet
	Shop = { "Helpers" }, -- Helpers > Lou's pass
	Advent = { "EventBooth" }, -- Event Booth > Advent
	SnowGlobe = { "EventBooth" }, -- Event Booth > Snow Globe
	Profile = { "Settings" }, -- Settings > the Profile tab (switch padKeep, issue 3294)
} :: { [string]: { string } }

-- child window -> the switch that must be on for its entry above to count (an entry added after windowBack went out)
WindowBackRules.SWITCHED = {
	Profile = "padKeep", -- (issue 3294) a gamepad's B on Profile went past Settings and closed everything
} :: { [string]: string }

-- The window `child` goes back to when opened now, or nil: the first of its parents for which isOpen(parent) is true
-- (checked before UI.open hides the others). Never itself. `isOn` reads a switch (LiveFlags.isOn): an entry named in
-- SWITCHED counts only while its switch is on, and never without isOn.
function WindowBackRules.parentFor(
	child: string,
	isOpen: (window: string) -> boolean,
	isOn: ((key: string) -> boolean)?
): string?
	local parents = WindowBackRules.PARENTS[child]
	if parents == nil then
		return nil
	end
	local switch = WindowBackRules.SWITCHED[child]
	if switch ~= nil and (isOn == nil or not isOn(switch)) then
		return nil
	end
	for _, parent in parents do
		if parent ~= child and isOpen(parent) then
			return parent
		end
	end
	return nil
end

-- True when a close at `now` counts as one step back: a gamepad's B, the X pressed at `xAt`, or (tapOutBack on, issue
-- 4140) a tap on the dim outside at `dimAt` (os.clock, nil for never).
function WindowBackRules.oneStep(
	byB: boolean,
	xAt: number?,
	dimAt: number?,
	now: number,
	dimBack: boolean
): boolean
	return byB or WindowBackRules.byX(xAt, now) or (dimBack and WindowBackRules.byX(dimAt, now))
end

-- True when a close of a window whose X was last pressed at `pressedAt` (os.clock, nil for never) at `now` was that X.
function WindowBackRules.byX(pressedAt: number?, now: number): boolean
	return pressedAt ~= nil and now - pressedAt >= 0 and now - pressedAt <= WindowBackRules.X_WINDOW
end

return WindowBackRules
