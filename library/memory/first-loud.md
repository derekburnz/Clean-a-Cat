---
name: first-loud
description: Louder first Suds scrub and first goal bar a quarter full (issue 3684, firstLoud, PR 3694)
---
- From Masty's first minute video (research 3682). Switch firstLoud, first session change: live only on Derek's word.
- Scrub: Suds' patches need a third of the rubbing (FirstLoudRules.scrubNeed in ScrubController.rubAt, after Spot.toClear). Customers unchanged.
- Goal: PATH/VARIETY first goal "Wash a cat" (goal 1, bar only empty or full) swapped in place to "Wash 4 cats" (pays 25); GuideService.update sets count to 1 once save.suds is DONE, before a wash is counted, so the card opens 1 / 4 = 25%. Only n/4, 2/7, 3/10 land in 25 to 30%; picked 1/4. Costs 2 more washes before Hire Jo.
- stepAt and GuideViewRules.line take an optional `loud` last; RecapController's goalNow does not pass pace/word/loud (only uses the id).
- Traps: GuideRules.spec's allOn turns every new switch on, so a goal swap breaks "pays Wash a cat" (now runs with firstLoud off). BoardUpdates line max 60 letters (BoardReadViewRules spec). UI gate `--scene` takes the scene's name inside the file (FirstLoudGoal), not the file name. Full `prepush --full` UI gate does not finish in a cloud thread's 10 min call; run `node uigate.mjs --gated --scene <Name> --jobs 4` instead (about 2 min).
- Not yet seen in Studio or on a phone.
