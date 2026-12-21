---
name: counter-jump
description: Jump over the spa counter, invisible barrier boxes let players through (issue 3771, counterJump, PR 3781)
---
Derek 2026-12-21 9:49 AM ET: "i should be able to jump over my own counter not invisible barriers".

Cause: every counter piece model has an invisible `_Barrier` part 13.6 studs tall on top (`_Counter_Barrier`, `_CounterPlace<i>_Barrier`, wall counter's `CleanACat_Area_SpaCounterWall_Barrier`). Model area convention: stands that block players get one `_Barrier` box.

Fix: server `CounterJumpService` sets CanCollide false on those parts (CounterRules.isBarrier) while switch counterJump is on; watches Workspace.SpaPlots DescendantAdded so redrawn plots and counterGrow pieces follow; off restores only parts it marked (attribute CounterJumpOpen). Applies to every plot's counter, not only the owner's.

Traps: key `counterHop` was taken (cat hop effect, issue 1725). New switch needs a code-map line in library/_shared/code-map/ or vault checks fail. Strict types: cast to BasePart before setting CanCollide.
