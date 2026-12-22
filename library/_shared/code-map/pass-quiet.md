areas: [ui, gameplay]
---
- No pop up on a new CatPass level (issue 3906, switch passQuiet): `src/server/Services/CatPassService.luau` (add), `src/shared/CatPassRules.luau` (announces); spec in `tests/specs/CatPassRules.spec.luau`. The red "!" is `CatPassController.luau` (setSideAlert).
