--!strict
-- giftsNoFlash: (issue 4741) the Play gifts window opens at its real size the first time too. Its gift cards were sized
-- from the window as it stood before its first draw, empty, so for a moment it was taller than the whole screen. Read by
-- UI/PlayGiftLadder (drawOpen) and UI/Window (holds). Client only, no remote or save change; needs tabFill.
return { default = "off" }
