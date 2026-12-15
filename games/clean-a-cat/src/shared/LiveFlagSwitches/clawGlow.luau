--!strict
-- clawGlow (issue 3180, round 4 of the wash loop polish): in the claw step every claw still to clip glows in two
-- tones (a butter yellow core in a berry brown rim) drawn over the water, so it shows on black, white and orange fur;
-- the next claw pulses and a clipped claw stops glowing. Client only and cosmetic. Read by Effects/ClawGlow through
-- Controllers/EffectsController. Its go-live line is docs/growth/go-live/clawGlow.md.
return { default = "off" }
