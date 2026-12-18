--!strict
-- tagBig (issue 3492, with tagAlways; Derek 2026-12-17: "also make the bubbles at least 2x bigger"): the cat face
-- bubbles over waiting counter cats are twice their tagAlways size at every distance, 1.7 of the old size up close
-- and never under 0.9 far off (shared/RarityMarkRules.big and scaleAt; CounterCardController reads it). Pictures
-- only, this device only, nothing on the server. Off: the tagAlways sizes.
return { default = "off" }
