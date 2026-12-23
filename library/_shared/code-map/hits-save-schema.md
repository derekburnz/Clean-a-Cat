**If you change `games/clean-a-cat/src/shared/SaveSchema.luau`:** it says what one player's save holds (`Save`, `template`) and how an old save is brought up to date (`migrate`). Pure, no Roblox services.
**Hits** (change or rerun with it):
- Old saves. Never rename or reuse a field. A field old saves need a value for raises `VERSION` with a step in `migrate`; one they may lack needs no bump (the steps are at the top of the file). Add a case to `games/clean-a-cat/tests/specs/SaveSchema.spec.luau`.
- Old servers. A publish reaches new servers only, so a server of the live build still loads saves that newer code wrote: `games/clean-a-cat/tests/specs/SaveCompat.spec.luau` feeds main's save to the live build's reader, `games/clean-a-cat/tests/specs/fixtures/LiveSaveSchema.luau` (written by `games/clean-a-cat/tools/live-save-fixture.sh` after each live push, never by hand). The feature that writes a new field stays behind an off switch until every server has the new code.
- Reset. `games/clean-a-cat/src/shared/ResetRules.luau` lists what "Reset my game" keeps (receipts, passes, what Robux bought): a new paid field goes in its kept lists, with a case in the `ResetRules` spec beside the others.
- The claim rule: a "Claim work" issue first (`.github/ISSUE_TEMPLATE/claim.yml`), newest main merged right before review, and Review-QA at high effort for saves (`library/coordinator/CONTEXT.md`).
**Does not hit** (do not open these for it):
- `games/clean-a-cat/src/server/Services/DataService.luau`: when a save loads and is written does not change with its shape.
- `games/clean-a-cat/src/client/`: no client file requires it. The client sees a save only as the attributes and remotes the services send.
