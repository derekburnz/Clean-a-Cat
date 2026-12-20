---
name: claw-nails
description: Claw step waiting claws drawn as real nails (issue 3498, clawNails, PR 3514)
---
- Derek 2026-12-17 6:41 PM ET, picture of clawPick's cream boxes on a pink paw: "these still look highlighted make the nails look more like nails and not white highlights the yellow highlighting is good tho".
- Build: Effects/ClawGlow with switch clawNails (needs clawPick): each waiting claw is a ConeHandleAdornment nail, horn DCC2A8, out of a pink sheath cone E58E9E, Shading XRayShaded (lit, draws through water), no outline. Next claw keeps the yellow boxes; draw() swaps Visible between cones and boxes. ClawGlow reads the switch itself through LiveFlags (EffectsController untouched).
- Unchecked: assumed a cone's base sits at its CFrame and points along LookVector. If nails point into the paw on dev, flip dir in show().
- Traps: the spec runner has no CFrame and no Color3:ToHSV; keep pure functions to Vector3 and numbers. A new switch needs a library/_shared/code-map line or prepush's vault check fails.
