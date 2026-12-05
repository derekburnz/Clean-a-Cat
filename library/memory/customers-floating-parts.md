---
name: customers-floating-parts
description: Why Clean a Cat customers drop body parts, and the Cat Cafe way that fixes it (issue 1390, 2026-11-30)
metadata:
  type: project
  modified: 2026-11-30T13:35:33.454Z
---

Derek on 2026-11-30 asked again about customers "floating body parts", even with jointParts on in dev. A deep dive of his old game (derekburnz/Cat-Cafe, public, readable by anonymous clone) found that Cat Cafe's customers were client-only: flat loose-part models, one BulkMoveTo draw from rest each frame, and the server never touched them. Clean a Cat's customers are built by the server (FigureService) and then walked, posed and hidden by the client, so their ownership is split.

The plan is in issue 1390: a `localCustomers` switch, with Gameplay leading and Motion-FX on CustomerMotion. Model-Agent offered flat townsfolk twins. The write-up and code are in derekburnz/Roblox-Asset-Library PR 3 (guides/customers-in-one-piece.md).

**Why:** jointParts (issue 1240) fixed pivot drift but not the split ownership.
**How to apply:** don't re-diagnose. Follow 1390, and treat any new decorative NPC as client-owned.
