--!strict
-- tabRowFirst (issue 2868, UI QA pass 2714 round 5): a window's tab row stays still from the first tab tap on.
-- Every tab of the Upgrade window grows its list alike to the room (UI/BuildWindow); a window hung from a tab keeps the
-- group's scale while it slides in, and a list that grows to the room ends at one place however it got there; a
-- window's own tab tap after it settled keeps its top edge (Quests); a grown list's edge stays off a row's outline;
-- and a list trim that cannot shorten the card is not retried forever, so the CatPass window is placed and the coin
-- pill steps away (UI/Window). Off by default.
return { default = "off" }
