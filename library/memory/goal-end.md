---
name: goal-end
description: Goal card and guide asks of 2026-12-21: goalEnd, barRound, hireLead, takeQuiet, doneClose (PRs 3795, 3805, 3815)
---
- Derek 2026-12-21 (9:27 to 10:14 AM ET), all behind off switches:
- goalEnd (issue 3734, PR 3795): past the guide's fixed list the endless "Wash N cats" (GuideRules.MORE_ID "washMore") never counts, pays or toasts; GuideViewRules.line's last arg gives no line, so no card, Go, recap Claim! arrow or stuck pointer. QuestTracker.isShown: with guideQuest on the card never falls back to the quest list (questTracker is on).
- barRound (same PR): ClipsDescendants clips square, so a small pill fill poked past a round bar end. UI/RoundFill.set(fill, share) uses the bar's AbsoluteSize ratio (UIScale safe): width = ratio + share x (1 - ratio). Put on 16 rounded bar fills in src/client/UI. New rounded bars should use it.
- hireLead (issue 3798, PR 3805): on a hire step (target button "Hire") GuideController.lead arms the goal arrow with no time limit: HUD Helpers button, then Hire inside; FirstTaskController.spot hides "Take the cat". Not gated on coins (a thread's pick).
- takeQuiet (issue 3806, PR 3815): everyTip's 2 s idle repeat of Take/Tub tips only while the guide is on its list's first goal (TakeQuietRules.repeats, ShowHow.step).
- doneClose (issue 3807, PR 3815): a goal whose Go target is a button in a window closes that window when done (ready or moved past), unless the next goal uses the same window (GuideController.closeDone).
- Traps: GuideRules.spec's allOn and paced exclude END_FLAG (else washMore cases fail). Running stylua on all of tests/ reformats unrelated specs; pass only your files. Vault check wants a UI gate scene for a new UI file; a helper that draws nothing gets an allow line.
- Not yet seen in Studio or on dev.
