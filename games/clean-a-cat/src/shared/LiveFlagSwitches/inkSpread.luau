--!strict
-- inkSpread: the join on a slow device (issue 4514, shared/FrameShare): when a whole window or the HUD arrives, the
-- outlines of its words (UI/TextInk) are finished a few each frame, the words on screen first, not all in one go.
return { default = "off" }
