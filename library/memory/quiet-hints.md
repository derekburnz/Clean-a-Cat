---
name: quiet-hints
description: Sound-only hints given a picture (issue 3840, quietHints, PR 3845): heartLow pulse, workerDone check
---
- From the sound-off first minute pass (issue 3685, PR 3836, findings 5 and 6).
- heartLow: switch quietHints makes the counter card heart beat twice with a rose glow when the bar hits the grumpy line (UI/CounterCard.pulse, CounterCardController hooks Moments.HeartLow only while on). Reduced Motion: glow only.
- workerDone: no change. helperPopups and helperPopFx are not held on dev and live = dev (live 100 to 102), so the helper popup already shows. If either is ever held, workerDone goes sound-only again: add a pad burst then.
- Trap: stylua is not on PATH in a cloud thread; the pinned one is /root/.cache/cleanacat-tools/stylua-2.1.0/stylua (after prepush has run once). Vault check fails a new switch with no code-map file in library/_shared/code-map/.
