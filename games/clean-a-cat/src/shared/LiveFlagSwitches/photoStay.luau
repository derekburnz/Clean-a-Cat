--!strict
-- photoStay: (issue 3305, a playtester on live: "graphics are lost after the picture and before the bow is put on")
-- the camera snaps 0.5 s after it shows (0.15 s with washTrim), so the bow is seen going on, and the cat stays in the
-- tub until the print ends and the screen changes (it left 0.45 s before, leaving an empty tub). Numbers in
-- Shared/PhotoStayRules; read by WashWaitRules.snap and LoopQuickRules.leave. Client only. Needs washNoWait.
return { default = "off" }
