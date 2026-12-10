--!strict
-- tabRowCalm (issue 2860, UI QA pass 2714 round 4): a tab's red "!" in a window's tab row (UI/WindowTabs) is a small
-- dot on its picture's corner that takes no width, so the pills after it no longer slide when it comes or goes; and a
-- window's heading resize while the window is being placed (UI/Window) no longer places it again inside itself (the
-- "Maximum event re-entrancy depth exceeded" error). Off by default.
return { default = "off" }
