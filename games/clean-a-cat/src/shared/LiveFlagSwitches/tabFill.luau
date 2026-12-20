--!strict
-- tabFill: issue 3595, Derek 2026-12-19: "menus like the daily reward menu show a bunch of empty space". A tab
-- window's content fills its group's shared frame: UI/Window tells each tab the room under its content
-- (Window.fillSpare), Daily's cards grow into it (CheckinCard), and Play gifts' board takes the card's whole width and
-- the room's height (PlayGiftLadder, PlayGiftBoard). Client only; needs tabFrame.
return { default = "off" }
