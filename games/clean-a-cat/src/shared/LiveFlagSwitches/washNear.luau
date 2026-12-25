--!strict
-- washNear: on a phone the wash camera stands closer, so the cat is up to about 29% larger, as close as keeps the tool
-- table on his right and the photo camera on his left in view; the photo camera stands beside the tub with its body in
-- sight. Tablets, computers and consoles keep their view. Issue 4629; read by Spa/WashView (near) and, through it,
-- ScrubController's photoFoot (Shared/WashNearRules). Needs washScreen, toolTableRight and photoInView, and listTrim (a
-- full task list would reach the photo camera). Client only; off by default.
return { default = "off" }
