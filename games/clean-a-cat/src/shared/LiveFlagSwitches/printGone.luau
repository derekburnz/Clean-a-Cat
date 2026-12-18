--!strict
-- printGone: (issue 3500, Derek 2026-12-17) the big photo print (bigPrint) flew into the recap card for a quarter
-- second after the card drew, so it showed over the "Nice wash!" recap. With the switch on it shrinks a little and
-- fades at its place in the print's last 0.22 s and is gone 0.04 s before the print's end, when the card draws; a
-- recap that shows sooner hides it at once. No timing change. Read by Effects/PhotoFx at each tap, drawn by
-- Effects/BigPrint. Client only. Needs bigPrint (and its needs).
return { default = "off" }
