# Review: PR 1848, counter cats keep their pose (1840) and leavers walk round neighbours (1723)

Review-QA: CHANGES NEEDED at head fb7abd1 (issues 1840 and 1723, switch walkAround; the 1840 fix has no switch).

Date: 2026-12-06. Reviewer: Review-QA-Agent. Skills: code-review-checklist, remote-security-checklist, luau-conventions.

## Checked
- `git diff --stat` against the merge base (053516c): 5 files, 127 added, 7 removed. All in `src/client` (Controllers, Effects) and `tests/specs`. No vendored file, no model file, no hot shared file (LiveFlags and Remotes untouched).
- No remote, save, purchase or player text in the diff. The remote-security checklist has nothing to apply: everything is client-only drawing between spots the server already chose.
- `CatMotion.rest` and `CatMotion.carry`: the maths matches `placeBody` (`target = lift * home * offset`, so `pose = home^-1 * target`, and the pivot is `body * k`). `poseOf` returns nil unless this module left the body where it is, so a cat moved by anyone else, a held cat (no rig) or an unposed cat falls back to a plain `PivotTo`. `carry` updates `home`, `target`, `written` and `anchorAt` the same way `placeBody` does, so the next step neither undoes nor repeats the move.
- `CustomerWalkController.slideCounterCat`: the one `PivotTo` line now goes through `CounterHop.move`. With counterHop off, `place` still gives the plain lerp, so the old path is the same apart from the pose being kept (the bug fix).
- walkAround: the key is already in `LiveFlags.KEYS` and `OFF_BY_DEFAULT` (PR 1842), and its KEYS line already names the leaving half. With the switch off `wayYaw` returns `yaw(false)`, the old quarter turn, so the old behaviour is exact. `WalkRules.wayOut` is merged with specs. `wayYaw` runs once per leave (one `GetTagged` scan), not per frame. The leaver is left out of the scan. The Vector3 compare `way ~= sideways` is by value and `wayOut` returns its `side` argument unchanged, so it is safe.
- New pure `CustomerLeave.yaw` has a spec.
- Scope: one bug fix plus the leaving half of a switch that already exists, both in the customer line. Allowed under the "small fixes in the same area" rule; no new feature switch.
- CI at fb7abd1: every check green (unit tests, strict types, UI gate on all sizes, line checks, Rojo/luau-lsp/Selene/StyLua, claim checks).

## Findings
1. **Should-fix, `games/clean-a-cat/src/client/Effects/CounterHop.luau` lines 66 to 76.** The `CounterHop.move` block is pasted twice: once correctly at the top level (lines 80 to 89), and once inside `CounterHop.place`, after the switch check. With counterHop on, every call to `place` (every frame of every counter cat's slide) assigns a new closure to `CounterHop.move` with a fresh `CatMotion = nil` upvalue, so each next call runs `script.Parent:WaitForChild("CatMotion")` and `require` again and makes a new closure. It works, because `require` is cached, but it is per-frame churn on phones (checklist section 3, Phones), a module's public function rewritten from inside another function, and a trap for the next reader. **Fix:** delete lines 66 to 76 (the inner `local CatMotion` and the inner `function CounterHop.move ... end` with its comment). Nothing else changes.
2. **Nit, same file, the top-level comment above `move`:** "CatMotion puts its idle pose back on every frame". `carry` keeps the pose on every frame of the slide; CatMotion itself still steps about every 4th frame. Reword if you touch the line anyway.

## Lines
Restart: none needed. Client only; new servers get it, old servers keep the old slide and leave.

QoL: counter cats no longer dip 0.23 studs every 4th frame while the line steps down (all players, no switch). With walkAround on, a leaver whose right side is blocked turns round and walks straight back instead of through a neighbour. No UI change.

Sync test (dev, after the fix merges; walkAround already on in dev, check counterHop both on and off):
1. Fresh place built from main (`rojo build`), Studio Play, let at least three customers queue with cats on the counter. Move the character only with `_G.qaWalkNamed` (skill `studio-test-movement`).
2. Finish one wash so the line steps down. Sample each counter cat's Body Y every 0.1 s during the step-down. Pass: no 0.2+ stud dips; the cat's loaf or sit pose holds the whole slide and it lands at the new spot posed. Run once with counterHop on (eased hop) and once off (plain slide).
3. Leave with a neighbour on the leaver's right (the middle customer). Pass: the leaver turns half round and walks straight back from the counter, never through anyone, and fades.
4. Leave with a clear right side (the right-most customer). Pass: the old quarter turn and sideways walk.
5. Turn walkAround off in Studio's switch store and repeat 3. Pass: the old quarter turn (walks through the neighbour, as before).
6. Reduced Motion on: leavers fade in place; counter cats slide with no hop and no dip.
7. Output window: no new errors or warnings in any step.
