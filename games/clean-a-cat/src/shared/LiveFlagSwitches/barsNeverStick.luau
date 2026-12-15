--!strict
-- barsNeverStick: the Brush and Foam bars never sit still while the player works on the cat (issue 3179). Brush: every
-- stroke's worth of brushing anywhere on the cat counts, for the part under the brush or else the nearest part still
-- to do, and the bar creeps up between strokes. Foam: the bar follows the rubbing itself and is full at 90% of it.
-- Rules in Shared.BarsNeverStickRules; read by ScrubController and Spa/BrushParts. Needs brushParts and washMeter for
-- the brush half.
return { default = "off" }
