--!strict
-- padRoom (issue 3679): with a gamepad (windowBig's PC width, 1.2 times a window's own), a window is never wider than a
-- touch screen's window in the same room, so on a sideways notch phone Settings and its X stay out of the notch
-- strips. Read by UI/Window (Window.wide).
return { default = "off" }
