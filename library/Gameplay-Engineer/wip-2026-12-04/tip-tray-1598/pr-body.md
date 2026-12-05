
Part of #1598

## Why

Sync-Agent's Studio run on dev (2026-12-04): when More is opened during the opening, the tutorial's tip pill ("1 / 3 Open the box") sits over the More tray's top row. A new gate scene shows it covers Pets, Index and Settings on a phone and on a desktop. Taps went through, but a child could not see what they were tapping.

## What

- `TipLine.setAside(on)`: with the new switch `tipTray` on, the pill is hidden while the More tray is open and comes back when it closes. `TipLine.isShown()` stays true, so the tip still holds the top line and the wash step bar does not pop in under the tray.
- `SideButtons` tells the tip line whether the tray is showing on every redraw, the same place it tells the Starter Pack's side ad to step aside.
- New gate scene `HudTidyMoreTip`.
- New switch `tipTray`, off by default (rule 16: the tip line is tutorial UI). With it off nothing changes.

## Test plan

- [x] Strict types, `LiveFlags` tests, UI gate with the new scene (looked at the phone and desktop pictures: before, the pill covers three tiles; after, the tray is clear), `prepush.sh`
- [ ] On dev with a new save (Settings, Reset my game), while "1 / 3 Open the box" shows, tap More: the pill goes away and every tray tile and caption can be seen. Tap More again or tap elsewhere: the pill is back with the same words.
- [ ] Open a window from the tray (Settings): the tray closes and the pill is back behind the window, as before.

## Rollback

Turn `tipTray` off.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

