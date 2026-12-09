--!strict
-- phoneSteps (issue 2383, Derek's phone test 2026-12-08: "on mobile the circles showing progress of steps change from
-- numbers to circles and are too low same with bar, the actual text inside the bar showing progress feels off and
-- kinda buggy sometimes also like its stuck as a bubble inside the bar"): the wash's step circles carry their step's
-- number until it is done (then the tick); on a phone the step line moves up into Roblox's top bar row when it fits,
-- so the circles and the wash bar sit higher; the bar's cheer ("Almost!") is outlined white words sized to the bar,
-- with no white pill and no pop, and its outline fades with its words. Read by UI/HUD/PhoneSteps, UI/HUD and
-- UI/HUD/WashMeter. Client only. Its go-live line is docs/growth/go-live/phoneSteps.md.
return { default = "off" }
