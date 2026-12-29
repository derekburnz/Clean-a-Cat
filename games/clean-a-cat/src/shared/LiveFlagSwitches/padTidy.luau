--!strict
-- padTidy: issue 5132: on a controller there is no Menu hint during a wash (it lay on the first step), no wash hand and hints on the
-- result card, and a stick still held from the walk does not push the hand off the cat as it shows (UI/PadMenu,
-- Spa/PadCursor, ScrubController.padTick). Needs padMenu and padWash. Client only. First session.
return { default = "off" }
