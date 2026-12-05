
Closes #1703
Closes #1705
Part of #1598

Three small fixes to the tutorial's tip line (the pill at the top middle that says "1 / 3 Open the box"), found by Sync-Agent's Studio runs on dev on 2026-12-04. They share one pull request because they are small and in one area (rule 5). Each has its own commit and its own switch, off by default, so each can be rolled back alone (rule 16: the tip line is first session UI). All three are client only: no remote and no save change.

## 1. A notice drops below the tip line (`toastUnderTip`, issue 1703)

**Why.** While the opening's tip is up it covered a notice completely (the supply toast at 643,8 under the tip's pill at 605,6). With `toastTop` the notice drops below the wash meter but knew nothing of the tip line, which has the same spot and draws over it.

**What.** `UI/ToastCard`: with the switch on, while the tip line shows, its pill and the lip under the pill join the pieces the notice drops below. The tip's holder has no size of its own and hides as a whole, so the holder's `Visible` decides and the pill gives the box. This is the only change to `ToastCard` (a hot file). New gate scene `ToastTopTip`.

## 2. "Pick him up" leaves when the scene ends another way (`pickTipClear`, issue 1705)

**Why.** Two minutes after the box opens with no pick up, the server puts the kitten in the tub by itself (`SudsRules.CARRY_SECONDS`). The client ends the opening scene then, but only the pick up itself ever took "Pick him up" off the tip line, so "2 / 3 Pick him up" stayed over the wash's step line. A new player who opens the box and waits gets this.

**What.** `OpeningController` only: it remembers that "Pick him up" is the tip showing (`pickTipShown`), the same way it already does for "Open the box", and `clearScene` takes it off with the switch on.

## 3. The tip pill steps away while the More tray is open (`tipTray`, issue 1598)

**Why.** When More was opened during the opening, the pill sat over the tray's top row and covered Pets, Index and Settings, on a phone and on a desktop. Taps went through, but a child could not see what they were tapping.

**What.** `TipLine.setAside(on)`: with the switch on, the pill is hidden while the tray is open and comes back when it closes. `TipLine.isShown()` stays true, so the tip still holds the top line and the wash step bar does not pop in under the tray. `SideButtons` tells the tip line whether the tray is showing on every redraw, the same place it tells the Starter Pack's side ad to step aside. New gate scene `HudTidyMoreTip`.

## Test plan

- [x] Strict types, unit tests, UI gate with both new scenes at every size (looked at the pictures: the notice sits under the pill; the tray is clear of the pill), `prepush.sh`

On dev with a new save (Settings, Reset my game):

- [ ] While "1 / 3 Open the box" shows, cause a notice (buy a supply): it sits just below the pill and can be read in full. With no tip up, a notice sits where it did before.
- [ ] While "1 / 3 Open the box" shows, tap More: the pill goes away and every tray tile and caption can be seen. Close the tray: the pill is back with the same words.
- [ ] Open the box, then do not pick the kitten up. After two minutes he is in the tub and the tip line shows no "Pick him up"; the wash's own step line is readable.
- [ ] The usual path: open the box, pick him up ("Pick him up" goes), carry him ("Wash him" shows), set him down (it goes).

## Rollback

Turn off the one switch for the part that misbehaves: `toastUnderTip`, `pickTipClear` or `tipTray`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

