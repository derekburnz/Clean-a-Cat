areas: [ui, gameplay]
---
- No pop up on a new Cat Index stamp (issue 4022, switch stampQuiet): `src/server/Services/IndexService.luau` (stamp, stampMark), `src/shared/IndexRules.luau` (announces); spec in `tests/specs/IndexRules.spec.luau`. The New! tags are `IndexWindowController.luau` (newCats) and the wash result's chip.
