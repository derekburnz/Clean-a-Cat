---
name: globe-open
description: Snow Globe opening pop-up (issue 3588, switch globeOpen, PR 3617): design, limits, traps
---
# Snow Globe opening (Derek 2026-12-19 ~7:48 PM ET)
Ask: "add a gacha opening animation and make it much more clear as to whats obtained".

Built (switch globeOpen, off): UI/GlobeOpen (own ScreenGui, DisplayOrder 48) started by GachaController when the EventGacha remote carries results. Globe shakes in best rarity glow, bursts; then each item big (stars, name, kind "Cat outfit"/"Spa look"/"Pet", rarity pill, "New!" or "+N shards"); x5/x10 end on a summary grid with new count and shards. Skip bottom right. Rules in shared/GlobeOpenRules.
Kept off GachaWindow/EventBoothWindow (issue 3587 redesigning them at the same time).

Sound: switch globeChime (issue 3630, PR 3635, merged): existing cues only (collarJingle, crateOpen, revealChime, petReveal, giftClaim), played from GlobeOpen through client/Audio; no Moments change needed. Gate pictures are wireframes.
Traps: a Skip button in the 66 px band fell under 44 real px on small phones: buttons go in the bottom row sized 44/scale; a grown button makes the card taller, so recheck fit (a06 ran 3 px off). `uigate.mjs --scene A,B,C --profile p` runs several scenes at once (much faster than one per call).
