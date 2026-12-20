---
name: bell-wait
description: Bells side chip waits for the wash recap (issue 3507, switch bellWait, PR 3530): design, traps
---
- Derek 2026-12-17 6:46 PM ET: the bells "+N" side pop fired right at wash end and sat under the recap; show currency changes after the recap closes.
- Build (PR 3530, switch bellWait, needs hudDeclutter): BellPill looks again 0.6 s after a gain; while the recap is open or on its way (RecapController calls BellPill.recapComing(print wait + 1 s)) bells collect; 0.35 s after close one chip with all held bells shows, even one gain. Cap 45 s. Rules shared/BellWaitRules.
- Other wash end pops: the big reward popup already waits (recapCalm); coins show on the recap. Nothing else fires at the side.
- Gate traps: BellPill's gain counts carry across scenes (a lone gain from an earlier scene rides along), so the After scene checks "+450 or more"; the gate's picture is taken after the settle, past the chip's 1.8 s life, so it asserts in code. Under scene must check within 1.2 s or the old chip has already faded.
- Not seen in Studio yet.
