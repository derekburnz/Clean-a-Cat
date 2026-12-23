**If you change the toast modules:** `games/clean-a-cat/src/client/UI/init.luau` (`UI.toast` and where a notice sits), `games/clean-a-cat/src/client/UI/ToastCard.luau` (the small card) and `games/clean-a-cat/src/shared/ToastRules.luau` (which kind of card a notice gets). They draw the short notices at the top of the screen.
**Hits** (change or rerun with it):
- `init.luau` is the UI module itself, so the screen check counts a change there as reaching every scene (the WIDE list in `games/clean-a-cat/tools/cloudcheck/uigate-pick.mjs`): `prepush.sh --screens` then draws 20 of them and the nightly full gate is the real check. Name the scenes of your own change with `--add`.
- The toast's own checks: `games/clean-a-cat/tests/specs/ToastRules.spec.luau` and the gate scenes in `games/clean-a-cat/tools/cloudcheck/uigate-scenes/ToastPlain.luau`.
- The HUD draws these cards too (`games/clean-a-cat/src/client/UI/HUD/init.luau` and `games/clean-a-cat/src/client/UI/HUD/StarterAd.luau` require `ToastCard`), so a new size or place also lands on the HUD's top row: look at a phone size.
- Derek's calls on notices, in `library/vault/preferences/ui-and-look.md` (no pop-ups over play, no empty colour block on a notice), and the claim rule: a feature PR adds its own lines, any other change is its own small PR (`library/vault/recurring/merge-conflicts-hot-files.md`).
**Does not hit** (do not open these for it):
- The server: no server file requires `ToastRules`; a notice's words come from the client's controllers.
- The wash result card and the goal card: `games/clean-a-cat/src/client/UI/Recap.luau` and `games/clean-a-cat/src/client/UI/HUD/GoalCard.luau` are not toasts.
