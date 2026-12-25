---
name: area-qa-live
description: Index page: notes on QA passes, the UI gate and its traps, live pushes
---
Add a new note's line here, not in MEMORY.md.

QA passes
- [ui-qa-pass](ui-qa-pass.md): the repeated UI and navigation pass (2714)
- [deep-qa-pass](deep-qa-pass.md), [deep-qa-pass-2](deep-qa-pass-2.md): deep QA of a merge range; rounds from 12 on
- [review-qa-traps](review-qa-traps.md): fast PR check, image gate, blind spots
- [asks-audit](asks-audit.md): Derek's asks vs dev and live (4002): gaps, method
- [bug-hunt-checklist](bug-hunt-checklist.md), [bug-hunt-ui-3706](bug-hunt-ui-3706.md): his live bug hunt and its fixes
- [studio-device-test-fixes](studio-device-test-fixes.md): Studio device test 2026-12-12
- [live-drift-checks](live-drift-checks.md): right on dev, missing on live
- [feedback-read](feedback-read.md): daily player feedback read (4274): last run read, counts, notes waiting

UI gate
- [screen-check](screen-check.md): prepush --screens (3702)
- [full-check-split](full-check-split.md): full check over 24 machines (3865)
- [window-checks](window-checks.md): loadsin and emptyspace checks (3594)
- [gate-order-leaks](gate-order-leaks.md), [gate-switch-reset](gate-switch-reset.md): scenes that leak into later ones, switch restore
- [github-only-gate-fails](github-only-gate-fails.md): red on GitHub only
- [tip-settles](tip-settles.md): nightly red of 2026-12-24, tip pill loop, how to trace a jitter
- [row-tap-wide](row-tap-wide.md), [fill-no-lift](fill-no-lift.md): dev-size reds of 2026-12-21

Live pushes, newest first
- [full-pass-ready](full-pass-ready.md): READ before a live push: which commit can go live in minutes (4248)
- [versions-line](versions-line.md): after a live push: the one line on dev, live and Studio versions (4247)
- [live-push-2026-12-22-evening](live-push-2026-12-22-evening.md): live 105 to 108
- [live-push-2026-12-22](live-push-2026-12-22.md): live 103 and 104
- [live-push-2026-12-20](live-push-2026-12-20.md): live 100
