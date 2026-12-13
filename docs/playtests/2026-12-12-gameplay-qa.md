# Gameplay QA pass, 2026-12-12 (issue 2941)

Code read at main b76deef, by loop: wash and tools, goals, quests and builds, helpers, hotel and spa, pets and first session, Christmas event, saves and migration. Gate on main: quick set passed, 3022 tests. Not a Studio playtest: every finding below was traced in code.

## Fixed in PR 2972 (one switch each, off by default)
| Issue | Severity | Finding | Switch |
|---|---|---|---|
| 2951 | high | New saves keep `createdAt` 0: return gift on the first join, D1/D7 funnels and holdout blind | `createdStamp` |
| 2952 | medium | Save takeover or crash: next join pays the whole last session as away time | `saveSeenStamp` |
| 2948 | medium | Repeated picks stamp the early bonus on every waiting customer (filed by the store QA pass) | `pickOneEarly` |
| 2954 | medium | Take a counter cat then Drop refreshes the door customer's early bonus and heart star | `doorFlagsKept` |
| 2955 | low | Golden Sponge pass does not lift the slow starter scrub | `spongePassSoap` |
| 2956 | medium (switch mix) | Counter stuck at 3 places with counterSteps on and buildCatalogue off | none |
| 2957 | low | Hotel stays booked under hotelBig pay about 0 where it is off | `hotelPayBooked` |
| 2958 | medium | Snow globe takes bells or Robux after every prize is owned | `gachaAllOwned` |
| 2959 | low | Bells gift mark and day bar do not reset at UTC midnight in game | `bellsNewDay` |
| 2960 | medium | Go on Open a play gift leads to the cat line (first session) | `goPlayGift` |
| 2961 | low | Trophies card shows a plain crate where a gold one is paid | none |
| 2962 | medium | Booth says Ends Jan 4; the event closes Jan 3 7 PM ET | none |

## Filed, not fixed here
| Issue | Area | Finding |
|---|---|---|
| 2963 | gameplay | Old servers erase looks packs, Winter Bells items and supplies they do not know (purchase loss on mixed servers) |
| 2964 | gameplay | Reset my game drops Robux records that are not passes |
| 2965 | gameplay | Advent doors follow UTC days: the Christmas Eve star door shuts at 7 PM ET Dec 24 |
| 2966 | gameplay | Presents waiting at the event end are lost |
| 2967 | gameplay | Christmas dates in comments say Dec 12 (code starts Dec 10 00:00 UTC); dev clock shift can settle tester saves |
| 2968 | gameplay | Opening tip count 1/3 to 3/3 if tubNoPill goes live before boxTip |
| 2969 | design | Late tool and look upgrades pay far less than their cards say; Counter4 adds nothing; tuning vs code numbers; starterSlow go-live needs |
| 2970 | design | Jingle Legendary on the odds page, Epic everywhere else |
| 2971 | gameplay | Old save refund can pay far more than was spent |
| 2949 | gameplay | Server wash time floor: answered on the issue (2 s a step floor exists; raise to about 4 s once honest times are measured) |

## Checked and sound
Pets cannot be doubled or lost; pet bonuses apply on the server only; Index rewards pay once; rejoining mid opening works; no first session window opens by itself; helpers have no stuck states; away pay is clamped to 24 h; hotel stays pay once and unknown stays are kept; plots never shared; supplies always buyable; quest and guide steps skip what is switched off; last tiers show done; save load failure kicks instead of playing on a blank save; snow globe odds shown match the roll; the event turns on and off without a restart.

## Not verified (needs Studio)
Hotel collect reach (26 studs from SpotGardenDoor) against the hotelWing and hotelPlay layouts: room 4 is about 23.5 studs by the model files.
