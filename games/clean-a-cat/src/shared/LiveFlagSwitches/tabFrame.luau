--!strict
-- tabFrame: (issue 3223; Derek's phone test 2026-12-15: "the menus are off centred and not using the entire screen")
-- every tab of one window group is one frame. A shorter tab's card (Supplies beside Upgrade, the CatPass and Awards
-- beside Quests, Profile beside Settings, Looks beside Pets, Free cat beside Play gifts) takes the height of the
-- group's tallest tab, so it fills the same box in the middle of the room and no longer hangs from the top with
-- blank room under it. Client only: UI/Window (keepOnScreen). Needs windowFit, windowCentre and tabRowStill. Off:
-- nothing changes.
return { default = "off" }
