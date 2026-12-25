--!strict
-- tagOneSize (issue 4586, with tagAlways and rarityRing; Derek 2026-12-25: "The changing of cat sizes, like the icons at
-- the counter on mobile, looks odd. Just keep it one steady size."): the face bubble and heart bar over every waiting
-- counter cat are one px size wherever the camera is, set by the screen's height alone, with no small face where
-- cats are close on screen and no pulse (shared/RarityMarkRules.oneSize and oneScale, CounterCardRules.oneBar;
-- CounterCardController reads it). This device only, nothing on the server. Off: sized by distance as before.
return { default = "off" }
