
A small pull request of its own for two hot shared files (`LiveFlags.luau` and the dev hold list). Words and a list line only; no behaviour changes.

## What

- `LiveFlags.luau`: the `scrubWear` and `turnWait` lines now end with "client only; off by default", like every other switch line. Review-QA's nit on PR 1696.
- `tools/opencloud/dev-switch-hold.txt`: a line for `openingReplay` with its reason. It is a testing tool that gives the game's owner the opening again on every join. In dev that showed "1/3 Open the box" over a spa that was already open, which no player has, so it was set false in the dev store by hand on 2026-12-04 (flags run 47411940165). The hold list is what the UI gate's dev state reads, so this line makes the gate match dev. `new-on` only turns on switches that have never been set, so the line does not change dev by itself.

## Test plan

- [x] `LiveFlags` tests, strict types, UI gate (phones, tablets and dev state), `prepush.sh`
- [ ] After the publish, the "Turn new switches on in dev" job says there is nothing new, and `openingReplay` still reads false in dev.

## Rollback

Revert the commit. To get the opening replay back in dev: run the `flags` workflow with target dev, action set, key openingReplay, value true.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

