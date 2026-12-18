--!strict
-- clawNails (issue 3498; Derek on dev, 2026-12-17: "these still look highlighted make the nails look more like nails
-- and not white highlights the yellow highlighting is good tho"): in the claw step each claw still waiting to be
-- clipped is drawn as a nail (a lit, pointed horn coloured cone out of a pink sheath, no outline) in place of
-- clawPick's cream boxes. The next claw's yellow look is unchanged. Needs clawPick on. Look only, client only.
-- Read by Effects/ClawGlow.
return { default = "off" }
