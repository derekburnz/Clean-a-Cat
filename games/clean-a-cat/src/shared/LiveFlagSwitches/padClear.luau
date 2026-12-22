--!strict
-- padClear: (issue 3882, from the 2026-12-22 Studio bug run) clean gamepad button pictures and a sure Menu button. A
-- button's picture is never drawn over its letter: the letter shows until the picture is there, then only the picture
-- on its dark disc (UI/PadKey). The select button always lands on the quick menu's first button (Shop), never on the
-- Quick Wash timer, Invite or Drop (UI/PadMenu; needs padMenu). Client only. Its go-live line is
-- docs/growth/go-live/padClear.md.
return { default = "off" }
