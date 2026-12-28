--!strict
-- giftsNoFlash: (issue 4741) no flash as a window opens. The dark sheet behind every window covers the screen from the
-- first frame and fades in (UI/WindowDim): it grew with the window's opening pop, so a phone's edges stayed bright for
-- the first frames, and a computer went dark in one frame. And the Play gifts window opens at its real size the first time too. Its gift cards were sized
-- from the window as it stood before its first draw, empty, so for a moment it was taller than the whole screen. Read by
-- UI/PlayGiftLadder (drawOpen) and UI/Window (holds). Client only, no remote or save change; needs tabFill.
return { default = "off" }
