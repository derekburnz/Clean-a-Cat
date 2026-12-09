# Look check for issue 2459 (2026-12-09)

## Setup
- Place: Clean-a-Cat-Dev in Studio, Derek's dev save, main at 78ee529b (dev publish 13:26 UTC passed).
- Switches: Studio's store (CleanACat_Flags_dev) differed from dev's (CleanACat_Flags): Studio had cameraClear, holdout, liveEvents, openingReplay, the split tests, starterNoClock, toolCursor and townGift on. A local plugin copied dev's set for the run, then was deleted.
- Sizes: phone iphone_7 at 667x375 (actual resolution), desktop 1502x801. Mouse clicks only, no real touch.
- Town and model views use a scripted camera with the HUD hidden. Player names on the leaderboard picture are covered.
- Nothing saved or published. Studio closed after the run.

## Results
| Item | Result | Notes | Picture |
|---|---|---|---|
| Shop 2335 | Pass on desktop, fail on phone | Phone: opened fresh, the window runs off the bottom edge. Old prices with a line through them ("99", "249") are too small to read on both sizes. | 2335-shop-desktop, 2317-shop-phone-reopened |
| Shop 2314 | Fail | Crates tab sells 1 and 5 crates with no odds and no info button on the card (odds rule). Pictures load at once. | 2314-shop-crates-phone |
| Advent card 2337 | Fail on phone | Third row of days cut off at the bottom, no bottom edge. Header says "Opens Sat 10:00 AM" on 9 Dec. | 2337-advent-phone |
| Phone windows 2317 | Fail | Shop, Advent, Build, Cats and Looks all start low and run off the bottom at 667x375. Build: the Upgrades tab sticks out past the window. Cats: only half a row of cats shows. Check-in fits but cuts words ("Skips a 1 h", "Skips 4 h,") and says "Next gift tomorrow" next to a Claim button. Helpers fits. | 2317-*, 2349-build-phone, 2258-looks-phone |
| HUD polish 2310 | Fail | Phone: the "Helpers" label runs into the Claim tile ("Helper:Claim"). Two goal trackers show at once ("1/3 Open the box" and "Goal 2/26 Hire Jo"). | 2310-hud-phone, 2336-hud-desktop |
| HUD declutter 2336 | Pass | Bow Day and "Soon" banners are small. Clutter from the two trackers is under 2310. | 2336-hud-desktop |
| Step circles 2383 | Pass | Goal circles and text readable at 667x375. | 2310-hud-phone |
| Tub in Build, Cats symbol 2349 | Pass | Tub tab in Build; Cats tile has its own picture. Desktop Build window fits. | 2349-build-desktop |
| Coin picture 2401 | Pass | Coin picture on HUD, Shop, Build, Helpers. | 2335-shop-desktop |
| Thank You card 2426 | Pass | In Shop Featured, 12 Robux, gold heart. Phone hides its description line. | 2335-shop-phone-resized |
| Helper pictures 2329 | Not tested | Pictures show; changing a look or apron needs a hired helper and would change Derek's save. | 2329-helpers-phone |
| Leaderboard titles 2322 | Pass with note | Three boards say what they rank. Supporters has no line under its title and no All time / This week tabs. | 2345-leaderboards |
| Looks luck chip 2258 | Pass | Chip shows on counted items only. | 2258-looks-phone |
| Tutorial arrow 2326 | Not tested | Derek's save is past the opening; needs a fresh save in a local build. | none |
| Build finish drop 2277 | Not tested | Needs a build to finish, which spends Derek's dev coins. | none |
| Lit tree spa look 2052 | Fail | Plain stacked rings, reads as a cake. 26 of 34 bulbs sit off the tiers (gap over 0.03 studs, largest about 1.2 studs, measured to the tier surface as a round shape). | 2052-lit-tree-bulbs |
| Hotel Wing 2423 | No fault seen in stills | Placed alone (not on the big plot), roof hidden to look in. Rooms, lock tape and lamps line up. Flicker needs a video on the real plot. | 2423-hotel-wing-inside |
| Group stand 2340 | Pass | | 2340-group-stand |
| Codes stand 2342 | Pass | | 2342-codes-stand |
| Advent board 2343 | Pass | Event booth beside it has a blank white sign (no screen on it). | 2343-advent-board |
| Travelling Stall 2344/2319 | Pass with note | Winter trees and the feedback stand crowd its right side; walk up rings almost touch. | 2344-travelling-stall |
| Leaderboard row 2345/2321 | Pass | A cat model sits on top of the Collectors board. | 2345-leaderboards |
| Feedback stand 2346 | Pass with note | Crowded against the Stall (see 2344). | 2346-feedback-stand |
| Ideas board 2347 | Fail | Big blank white screen. The town copy has no screen gui at all (streetBoard is on). | 2347-ideas-board-blank |
| Town ring 2324 | Pass with note | Clean and lit, but the sand ring round the tree is a large empty area. | town-worst-view-309k-tris |
| Spa interior 2325 | Not judged | Derek's save sits at the start of the spa; no clean inside view without walking. | none |
| Winter looks 2365 | Pass | Snow on trees and hills, lights, wreaths, gifts. | town-* pictures |

## Town triangle count
Quality level 21 (top), field of view 70, 13 views round the town ring:
- Worst eye level view: about 309,000 to 317,000 triangles, 219 draw calls (from the south east edge looking at the tree; picture town-worst-view-309k-tris).
- From above the square: about 406,000 triangles, 128 draw calls.
- From the tree looking out: 34,000 to 51,000.
Phones draw at a lower level, so their counts are lower; this is the top-quality figure.