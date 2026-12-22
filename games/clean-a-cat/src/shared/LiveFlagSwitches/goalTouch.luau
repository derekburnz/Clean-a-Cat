--!strict
-- goalTouch (issue 3877, Studio bug run of 2026-12-22): on a phone or tablet a tap on Go, or anywhere on the goal
-- card, did nothing, because the card took the touch meant for the tap button under it. With the switch the tap
-- button lies over the card and takes the press (UI/HUD/QuestTracker). Needs goalTapAll. Client only; first session;
-- off by default.
return { default = "off" }
