# Spa name sign trims (signDecor, issue 2580)

Derek, 2026-12-09, after the wreath came off every gate sign (PR 2592): "maybe remove it from sign for now and make custometics or upgrades change player sign".

## Hook
Your spa's name sign out front shows what you have earned. Walk the town ring and every sign looks different: flowers and a gold frame on one, a wreath and icicles on the next.

## What shows
The gate name sign on the town ring (`town.py` `_gate_sign`, its face `_Gate<k>_Screen`) gets one model per trim, each on its own spot so any mix looks right. Models: `CleanACat_Decor_Sign<id>` from `assets/clean-a-cat/blender/sign_decor.py`, built in the face's own frame.

| trim | comes from | where on the sign |
|---|---|---|
| Flowers | any Spa Sign upgrade (Wood, Neon or Gold, the Build line `SpaSign1..3`) | a planter of pastel flowers on the ground in front |
| Neon | Spa Sign tier 2 (Neon) | a pink neon tube round the name card |
| Gold | Spa Sign tier 3 (Gold), in place of Neon | a gold frame with gold corner studs round the card |
| Wreath | Winter Bells look Wreath owned | a wreath with a bow standing on the roof |
| Lights | Winter Bells look String lights owned | a cord of coloured bulbs hung post to post under the board |
| Icicles | Winter Bells look Snowy roof owned | icicles under the board's bottom edge |
| Pine | Winter Bells look Lit tree owned | a little lit pine beside the left post |

Picture: shared folder `model/issue-2580/sign-decor-sheet.png` (three signs: all winter trims, Neon tier, Gold tier with a wreath; a customer for scale).

## Rules
- **Owned is enough.** A trim shows as soon as its source is owned; the look need not be worn in the spa.
- **On or off in Looks > Spa looks (issue 2611).** One tile per owned trim, after the looks that can be tapped and before the locked ones; its picture is what gives it (the Spa Sign build's or the Winter Bells look's). Tap to take it off the sign, tap again to put it back. Owned only (no locked trim tiles), no luck chip. The trims turned off are kept as letters in the save's `catPass.wear.signOff` (no new save field); the server checks the save owns the trim (`RequestSignDecor`). Winter looks count while they count as owned for wearing (`christmasEvent` or `collectionBonus` on, as `PassWearService`).
- **Looks only.** No perk, not in the collection count, nothing new sold, no odds involved. The Spa Sign builds keep their own rare cat perk; the Winter Bells looks keep theirs.
- **Everyone sees it.** The server works the list out from the save and sets the Player attribute `SignDecor`; each client draws every owner's trims. No remote, no save field.
- **Free plot:** a plain sign.

## Build (this PR)
`shared/SignDecorRules.luau`, `server/Services/SignDecorService.luau`, `client/Controllers/SignDecorController.luau`, the seven models, switch `signDecor` (off), go-live line `docs/growth/go-live/signDecor.md`.

## Follow-ups
1. Model, issue 2603: take the winter town's row of bulbs off the gate signs (`winter_kit.gate`), so the Lights trim is the only sign lights and a plain sign stays plain. After PR 2592 merges (same function).
2. Design, not filed, later: trims for non-winter looks (the CatPass themes Mint, Peach, Lilac as a coloured ribbon) and a Gingerbread trim.
