--!strict
-- showMeArrow: (issue 2595, Derek 2026-12-09: "when doing tutorial with spudds and clicking show me show yellow arrows
-- beside what they should actually be clicking ... make sure it clears after done") after a Suds card's "Show me"
-- opens its window, a yellow arrow sits beside the row's Buy or Build button; with the window closed it sits beside
-- the HUD button that reopens it (the row lit again); it clears once the task is done or after a few minutes
-- (BubbleController, UI/GuideArrow, BuildWindow.buttonFor). First session, client only.
return { default = "off" }
