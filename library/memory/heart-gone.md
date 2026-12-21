---
name: heart-gone
description: Stray heart on cats' faces while washing (issue 3675, heartGone, PR 3676): causes, fix
---
- Derek on dev 2026-12-20 9:06 AM ET: "random heart on cats faces when washing".
- Two sources: the fussy cat heart (fussyCat, about 1 wash in 8; fussyCalm kept the heart, AlwaysOnTop billboard over the cat) and the hidden heart mark (hiddenMarks, 1 in 5) whose decal, since PR 3429 fixed the HeartFilled/Heart key, lies where mud[1] was, often the face.
- Fix behind off switch heartGone (client only): fussy moment never starts; the mark lies on the flank of the biggest `_Body` block toward the camera, head and `_Prop` hits refused, no floating icon fallback.
- Not seen in Studio. If Derek still sees a heart: the other heart sources are bowHearts bursts over owners (OwnerPickup) and customer heart bars (WashQuiet hides them in the wash).
