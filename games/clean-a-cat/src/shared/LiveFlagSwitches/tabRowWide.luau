--!strict
-- tabRowWide (issue 2837, UI QA pass 2714 round 3): the windows of one tab group (Settings and Profile, Play gifts and
-- Free cat, Pets and Looks) share one card width, the widest any of them asks for (UI/Window), so the tab row in the
-- band never slides sideways on a tab tap; and WindowTabs lays its row again at most three times per open, only when the X
-- really moved across, ending the "Maximum event re-entrancy depth exceeded" loop. Needs tabRowStill. Off by default.
return { default = "off" }
