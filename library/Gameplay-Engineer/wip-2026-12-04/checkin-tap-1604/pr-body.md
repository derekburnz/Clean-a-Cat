Part of #1604

## Why

Sync-Agent saw the Check in card showing partway through a Studio run on dev without being opened (noted on issue 1490). `calmStart` already makes it wait until the player stands still, but it still opens by itself. Design-Agent's call on 2026-12-04: "make the Check-in card a dot on its button plus a tap, behind a switch; no menu opens by itself is the rule".

## What

Switch `checkinTap` (off by default; goes on in dev by itself). Client only, no remote or save change.

- `CheckinController`: with the switch on, the card never opens by itself, by the old path or through the ask queue (its ask is dropped). Opening it from its button, and coming back to it after a look at a crate's chances, are unchanged.
- `MoreArrowController`: the red "!" on the Check in button, and so on the More arrow while the button is in the tray, shows while a day waits whether or not `moreArrow` is on. With the card no longer opening, the "!" is the only sign.
- `CheckinViewRules.opensItself` and `.alert` are pure, with 2 new tests.

## Test plan

- [x] unit tests, strict types, `prepush.sh`
- [ ] On dev with a day waiting: stand still for a minute. The card does not open. The Gifts button (or the More arrow when it is in the tray) shows the red "!". A tap opens the card, Claim works, the "!" goes.
- [ ] Turn `checkinTap` off on dev: the card opens by itself again once the player stands still.

## Rollback

Turn `checkinTap` off on dev.
