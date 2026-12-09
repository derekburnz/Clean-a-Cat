# Wall looks (switch wallLooks, issue 2578)

Derek, 2026-12-09: "too much wallpaper missmatching make it clean and simple and make cosmetics to change it if needed".

## What the player sees
- Every spa starts with one plain finish: the plot's cream walls with the mint wainscot. A build never papers the walls by itself.
- Looks (the round HUD button) > Spa looks lists every wall look the player owns. A tap puts one on (gold edge and tick); a tap on the one that is on takes it off, back to plain.
- One look at a time covers every wall, so walls never mismatch.

## Which looks exist
| Look | How it is owned | Luck |
|---|---|---|
| Plain (no look on) | always | none |
| Mint, Peach, Lilac walls | CatPass free track (as today) | as today |
| Winter Bells and advent looks | as today | as today |
| Bubble wallpaper | the Bubble Wallpaper build is built | none (a build's look) |

Later wall looks are added to `PassWearRules.BUILT` (a build) or the CatPass track, one line each, with their model.

## Rules
- Server decides: the save's existing theme pick (`catPass.wear.theme`) holds the choice, so there is no new save field and no migration. A built look counts as owned only while its build is in `stations` and the switch is on; turning the switch off leaves the pick saved but unworn.
- The Bubble Wallpaper build keeps its +tips perk and its place in the Decor line; its tile shows in Spa looks only once built (no locked tile, the Build window is where it comes from).
- Built looks are looks only: they never count toward the collection bonus.
- Nothing opens by itself and nothing goes on by itself when built.
