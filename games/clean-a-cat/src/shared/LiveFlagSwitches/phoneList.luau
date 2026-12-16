--!strict
-- phoneList: (issue 3297; Derek on a phone 2026-12-16: "its missing the side bar list of tasks being cleared") on a
-- short screen (a phone held sideways) the wash's tick list shows in a compact form at the left: one small row per
-- step with its picture, a tick once done, the current one gold. Before it a phone had no list, and its stand-ins
-- (the numbered circles, the tool tray's ticks) went with noStepCount and autoTool. Client only: UI/HUD/StepList.
-- Needs washChecklist. Off: no list on a short screen, as before.
return { default = "off" }
