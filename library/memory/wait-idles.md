---
name: wait-idles
description: Seated waiting owners' idle mix (issue 3494, switch waitIdles, PR 3522): cause, design, traps
---
- Derek 2026-12-17 6:40 PM ET: seated waiting customers all animate in sync; wants changing idles (phone, doze and wake, headphones and music, etc).
- Cause: Spa/OwnerPickup calls FlatFigures.adopt(copy) with no seed, so every waiting owner figure had seed 0 and CustomerPose.idle moved all heads as one. Fix reseeds a figure with seed 0 the first time it sits (switch on).
- Design: Effects/WaitIdle sets hook CustomerFigure.acting (after the seated pose). Acts look, phone, doze, music, stretch; never one twice in a row; all blend by figure.sit, so standing up drops the act and prop. Needs ownerSit on. Juno already wears headphones (OWN_PHONES): no prop, no hands to ears. Stretch skipped while the right hand carries.
- Props: parts in a child Model "WaitProp" (added to CustomerFigure.APART), built in the piece's frame as last drawn (figure.at[index] * pivot-frame place) then CustomerFigure.attach. Phone has a dark ink case (a pastel case vanished on pink shirts); headphones copy Juno's sizes from townsfolk.py.
- Look check without Studio: Blender sheet from the townsfolk model.json via rbx_render plus a Python port of the pose (shared folder work/3494-wait-idles/, script beside the picture). Arms only turn forward about X, so a 165 deg "stretch" reads as hands on the head: short arms, big head.
- Traps: specs load the module without Color3 (keep colours as RGB triples); luau-lsp wants a typed local (`local made: State = {...}`) before storing into a `{[any]: State}` table.
