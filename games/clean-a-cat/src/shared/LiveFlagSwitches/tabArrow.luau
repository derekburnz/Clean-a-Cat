--!strict
-- tabArrow: issue 4377: the goal arrow for a menu that is a tab of another (Supplies in Build) goes to that menu's HUD
-- button while it is closed, then to the tab, so it is not lost when a player closes Supplies before buying the
-- shampoo (GuideController, UI/WindowTabs). Needs goArrow and hudQuick. Client only. First session.
return { default = "off" }
