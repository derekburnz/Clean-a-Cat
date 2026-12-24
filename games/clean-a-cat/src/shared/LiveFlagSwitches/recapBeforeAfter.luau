--!strict
-- recapBeforeAfter: the recap shows the cat as he came in (muddy) beside how he leaves (clean), with an arrow and one
-- short wipe (issue 3093, UI/RecapBeforeAfter, read by UI/Recap; ScrubController keeps the level he came in at).
-- Client only, looks only. Its go-live line is docs/growth/go-live/recapBeforeAfter.md.
-- Off everywhere since issue 4173 (Derek, 2026-12-23: only the clean picture, no wipe): held off in dev by
-- tools/opencloud/dev-switch-hold.txt and set false on live. With it off Recap draws the one clean portrait.
return { default = "off" }
