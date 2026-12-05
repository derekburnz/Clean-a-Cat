
Follow-up to #1687 (closed by PR 1711). Two gaps in the see-through board, both under the same switch `boardFade`. No new switch: with `boardFade` off the new mark is never set and nothing changes.

## Why

- Sync-Agent's Studio check of PR 1711 passed all five steps and noted one gap: the Builder board's "come back" line is a BillboardGui on the bell. A BillboardGui cannot fade, so when it shows (a long build is running and the player cannot be asked for notifications) it would sit solid over a see-through board.
- Review-QA's nit on PR 1711: a board's parts and titles were gathered once, so anything added under a board later would not fade.

## What

- `BoardFadeRules.FADED_ATTRIBUTE` (`BoardFaded`): `BoardFadeController` sets it on a board's root while the board is see-through, at the same moment it turns the title screens off, and clears it when they come back.
- `BuildBoardController`, which owns the "come back" line, keeps it off while its board carries the mark and refreshes when the mark changes. Each controller still writes only its own things, so the two do not fight over `Enabled`.
- `BoardFadeController` listens for `DescendantAdded` under each board: a new part or decal is written at the next look (a tenth of a second), and a title screen that arrives on a faded board goes off at once.

Client only. No remote, no save change.

## Test plan

- [x] Strict types, `BoardFadeRules` and build tests, `prepush.sh`
- [ ] On dev, stand so the Builder board is between the camera and you: it fades as before and comes back solid when you step clear (the pass from PR 1711 still holds).
- [ ] If a long build is running on an account that cannot be asked for notifications, the "come back" line by the bell is off while the board is see-through and back when it is solid. This state is rare; it is fine to check it in Studio by setting the board root's `BoardFaded` attribute by hand.

## Rollback

Turn `boardFade` off, or revert this commit to go back to PR 1711's behaviour.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

