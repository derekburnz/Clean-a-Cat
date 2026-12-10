--!strict
-- windowBig (issue 2711): menus use more of the screen. On a touch screen (phone, tablet) a menu window takes the
-- whole width of the room, on a PC a fifth more than before, and a window whose list scrolls grows that list into the
-- room left above and below the card, so more rows show before scrolling. Read by client/UI/Window.luau (Window.wide
-- and keepOnScreen) and the windows that ask Window.wide for their width. Client only, no remote or save.
return { default = "off" }
