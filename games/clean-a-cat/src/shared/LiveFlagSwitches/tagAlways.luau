--!strict
-- tagAlways (issue 3286, with rarityMark; Derek 2026-12-16: "always show cat bubbles of what the cats are when in spa
-- area but make them smaller further away you are also they seem a little too big up close"): the face tag over each
-- cat waiting on the counter shows from anywhere in the spa (80 studs, not 32) and never drops to nothing where the
-- cats are close on screen; its size follows the camera's distance, 0.85 of the old size up close and smaller further
-- off (shared/RarityMarkRules.scaleAt; UI/RarityTag and CounterCardController read it). Pictures only, this device
-- only, nothing on the server. Off: the tag as before.
return { default = "off" }
