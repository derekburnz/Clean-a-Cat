---
name: spray-first
description: Perfume before the bow (sprayFirst) and leftover wash arrows (tapArrow), PR 3963
---
- Derek 2026-12-22, two off switches, client only, PR 3963. Not seen in Studio when written.
- sprayFirst (issue 3905): spray runs after the dry, before the bow. The wash plan carries the token "sprayFirst", so a switch change waits for the next cat. The bottle floats where the hand dryer waits (DryStepRules.mouth), bobs and puffs until the first press; a mouse hover does not take it. Not a Hints piece. Server order and pay unchanged.
- tapArrow (issue 3918): the bow's arrow hangs on the bow's Look model, and BowTable.drop only destroyed the outline, so it stayed over the tub when the step ended with no drag (Give up). The camera's arrow already cleared in code. Both now use the Pointer picture and show only while WashView.active().
- Gate traps: in dev's switch state h.flag(key, false) did not turn a dev-on switch off in my scenes (washView, listTrim), so a scene must pass with it on; stub a module function instead. listTrim removes finished rows from the task list.
