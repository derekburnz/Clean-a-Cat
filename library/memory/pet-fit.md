---
name: pet-fit
description: Bigger Pets window circles with whole pets inside (issue 3511, petFit, PR 3536): cause, steps left, traps
---
- Derek 2026-12-17 6:47 PM ET: pet pictures in Pets cut off on big models (Dragon wings, Midas fan and crown), circles too small. Pictures: shared folder work/3511-pet-fit/.
- Cause: pet portraits are head crops (ui_renders pet_portrait), so wide parts run off the picture's own edge.
- Fix: ui_renders `pet_whole` + ui_compose `_in_circle` (whole pet fitted inside the inscribed circle, outline included), 40 files CleanACat_UI_Portrait_PetWhole_<Name>.png. PetsWindow grows the picture up to 40 design px (phone 48 to 78 px); Portraits.drawPet uses PortraitIds `PetWhole_<Name>` when set, else the old face.
- PR 3536 merged 2026-12-18. Gate: 32 of 40 passed (PR 3541); Review-QA uploaded them, ids in shared folder notes/upload-ids/upload-ids-2026-12-18.txt, wired in PR 3544. Failed, keep face picture until redrawn and gated: Angler (lure knob), Bumble (antenna knobs), Knight (plume), Jingle and Sleet (pompom), Snowball (stick arm like a hand), Twig (forked antlers like fingers), Petal (skin tone body).
- 2026-12-18 the 8 were redrawn picture only (ui_renders WHOLE_FIX hide/cut/top, ui_compose RETINT for Petal) and passed the gate (PR 3546); ids merged in PR 3548. All 40 PetWhole ids are in PortraitIds. Done; petFit off on live until Derek's go. Part names: a pet's head piece is one mesh `_Prop`, back piece `_Prop2`, glowing bits `_Glow`.
- Trap: Review-QA uploads after its own gate PR merges; this thread uploaded too and made unused duplicate assets. Next time wait for Review-QA's ids note.
- a06dev keeps the 44 real px floor (tile fills the short screen). Rarity pill over the picture's foot was tried and dropped: it hid half the picture.
- Traps: cloud Blender is a venv with `pip install bpy==5.2.4 numpy pillow`; 40 pet renders take about 15 min. Gate SVGs to PNG: playwright setContent of the SVG (page.goto on the file timed out; no rsvg). Python `str.replace('return Portraits', ...)` also matched `return Portraits.IMAGES` earlier in the file.
