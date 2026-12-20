---
name: fuse-all
description: Pets window Fuse all and easier fusing (issue 3519, switch fuseAll, PR 3537): design, limits
---
- Derek 2026-12-17 6:52 PM ET: "make the fusing in the pet menu better", "easier to find/navigate the fusing", "maybe add a fuse all".
- Built (switch fuseAll, off): fusable tiles first with a gold rim and gold Fuse pill; gold Fuse all in the "Your pets" heading row; tap opens a confirm inside the Pets window (UI/FuseAllPanel) with one picture card per fuse, Back and Fuse all.
- Plan is pure (shared/FuseAllRules): cascades star by star, skips hotel and expedition pets, keeps slotted pets, max 100 fuses. Server (PetService RequestFuseAll) recomputes it and fuses only when the sig matches what the confirm showed.
- Gate: scenes PetsFuseAll, PetsFuseAllSure, PetsFuseAllMany passed at all 18 gated sizes. Pictures: shared folder work/3519-fuse-all/.
- Not done (possible follow-up): a red mark on the HUD Pets button when something can fuse.
