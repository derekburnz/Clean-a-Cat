---
name: deep-qa-pass-2
description: QA rounds from 12 on (2026-12-22): result, run times, how to rerun one gate part
---
- Method and rounds 3 to 11: [deep-qa-pass](deep-qa-pass.md).
- Round 12 (2026-12-22, issue 3861, main 2f0033f, before live 103; report docs/playtests/2026-12-22-qa-round-12.md; files work/3861-qa-round-12/): Derek asked for QA of the whole game overnight. UI gate in live's planned switch state at 749x388: 1,029 scenes clean. Menu crawl at three sizes clean. No exploit or lost save. Fixed PR 3863 (pets out on an expedition looked at home; sleeping twins; CatPass fallback coins paid twice; wash steps while carrying) and a second PR (Pets list canvas 4 px short, PetsOut scenes). Nothing filed. Next range starts after PR 3863.
- Live's switch state in the gate: in a throwaway worktree add the switches live keeps off to dev-switch-hold.txt and the studioi14 profile, never push.
- Times now: one dev-state size takes 50 to 90 min on GitHub, about 2 h on a cloud box shared with other checks (1,029 scenes). It is not hung: no output until the end.
- Rerun one lost part: `node uigate.mjs --sizes X --shard k/4 --save DIR`, then `--merge DIR` checks all four.
- Memory: never start a many-size `--scene` run without `--jobs 3`; twelve sizes at once killed a running gate.
- A new scene that turns on windowFit needs tabRowStill, and must be run after its neighbours (Looks, PetsOnScreen), not only alone.
