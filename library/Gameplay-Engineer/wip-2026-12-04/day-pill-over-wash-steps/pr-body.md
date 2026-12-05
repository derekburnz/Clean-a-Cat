Part of #1598

Two small fixes to pieces at the top of the HUD, both from Sync-Agent's runs on 2026-12-04.

## 1. The day event's line steps aside for the wash step line

At desktop size, during every wash, the Bow Day pill sat on the step line at the top centre and hid its middle ("Step 3 of 4 · Dr... yellow outline"). The line already steps aside for the wash meter (`WashMeter`), which shows only on the steps that have a bar. The step line itself (`WashSteps`) was not in that list.

- `DayBanner.luau`: `WashSteps` joins `WashMeter` in the list of top middle pieces the line gives way to. The line comes back when the wash ends.
- New gate scene `HudWashDay` (a wash while Bow Day is on). On main's code the scene draws the pill over the step line; with the change the pill is not drawn.

## 2. The More tray's tiles stand far enough apart for their captions

On dev `1854bf1f` at 667 x 375, "Settings" and "Supplies" were about 4 px apart and read as "SettingsSupplies". PR 1683 widened the gap by a fixed number, which was not enough on a real phone, where the font draws wider than the gate's.

- `SideButtons.luau`: the gap between tray tiles is now at least the widest caption showing (TextService's width times 1.2, the same room `DayBanner` gives a phone's font) plus 16 design px, less the tile. On a small phone that is about 17 px between those two captions.
- The `MoreTrayDay` scene now has six tiles as on dev, so the two captions stand side by side in the gate.

No new switch: neither is a new feature, and both are under the switches of the pieces they fix (`dayEvents`, `hudTidy`).

Not in this pull request: the opening's "1/3 Open the box" tip covers the tray's top row when More is opened during the opening (taps go through). The tip line is tutorial UI, so that needs its own switch and pull request.

## Test plan

- [x] UI gate at the main sizes, in dev's switch state and on tablets: no new findings
- [x] `prepush.sh`
- [ ] On dev at desktop size during a day event: start a wash, the day pill leaves the top centre for the whole wash and returns after it
- [ ] On dev at 667 x 375: open More, "Settings" and "Supplies" read as two words

## Rollback

Revert this pull request.
