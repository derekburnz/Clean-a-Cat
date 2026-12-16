# QA: every menu on every device (2026-12-16, issue 3223)

Derek's phone test (2026-12-15, iPhone 14 in Studio): the wash recap card sat in the bottom half of the screen, and menus did not use the whole screen. All in the cloud with the UI gate, no Studio. Method: project memory `ui-qa-pass` (issue 2714) and `menus-all-devices`.

## Result in short
- Every window is centered left to right at every size checked. The faults were up and down: the recap card hung low, and short tabs of a tab window hung high with blank room under them.
- Fixed: the recap card (in the middle, larger on phones), recap rows at Largest text, Suds's tip card on a TV, and one frame for all tabs of a window.
- Filed: five follow-up issues (small windows on phones, left menu on small phones, the coin offer ad, recap leftovers, a tab window's first open).
- Not done: the whole UI gate at the local extra sizes (a full run does not finish on a cloud thread). In its place every window and tab scene ran at eight dev state sizes, and each fix's own scenes at all gated sizes.

## What was checked
| Check | Result |
|---|---|
| Audit scene (local): opens every window, measures the card against the free room (under the top bar, inside the safe area) at 749 x 388 (Studio iPhone 14), 705 x 338 (A06), 844 x 390 and iPad mini, dev's state | all centered left to right; most 93 to 95% of the free width; lists below |
| Recap scenes at all 18 gated sizes plus 6 local (Studio iPhone 14, Large and Largest text phones, console, laptop, tablet in dev's state) | pass after PR 3233 and PR 3237 |
| Suds card, calm card, tip and arrow scenes at console in dev's state and 7 other sizes | pass after PR 3237 (22.8 px off the screen before) |
| 75 window and tab scenes at 8 dev state sizes (844, 667, 705 and 749 wide phones, notch phone, iPad mini, Fire 7, Large text phone) with `tabFrame` on | see the tabFrame PR |
| Quick set (types, selene, stylua, unit tests) | pass on each PR |

## Fixed
| What | PR |
|---|---|
| Recap card (`recapMiddle`): hung from Next cat's spot, so shorter cards sat low and under the coin pill. Now one frame per screen in the middle of the room under the top bar, scaled up on phones; the coin pill and goal card step away; waiting cat faces stay inside the card's foot on phones; Next cat stays at one spot | 3233 |
| Recap rows at Largest text on small phones: rarity chips touched their words (issue 3235) | 3237 |
| Suds's tip card ran off a TV screen: it did not count the TV safe edge of 96 px a side (issue 3234) | 3237 |
| Tab windows (`tabFrame`): Supplies, the CatPass, Awards and Profile kept their own shorter height and hung from the tab row with blank room below (202 px on an iPad mini for Supplies). Now each tab's card takes the height of the group's tallest tab, never past the bottom of the room | this PR |

## Filed
| What | Issue |
|---|---|
| Small windows on phones: CrateShelf 26 to 31% of the free width, TownMap 32 to 43%, Plus 41 to 50%, Rename 44 to 55%, Feedback 47 to 60%, HelperLook 48 to 68%, Queue 55 to 71%, PlayGifts 59 to 72%, SnowGlobe 59 to 74%, Gift 67 to 81%, Starter 78 to 93% | 3239 |
| A06: the left menu's second row touches the thumbstick zone (with the Starter button of PR 3220) | 3240 |
| The held `coinOffer` ad sits top middle on phones | 3241 |
| Recap leftovers: "Happy owner tip, doubled" touches a 3 digit amount in paired rows; a nine row card is 17 px off the middle; tablet and TV cards are centered but small | 3242 |
| First open of a tab window: Advent, Looks, Free cat and the Index tabs still hang from the top of the room until a second tab was seen (issue 2852's rule) | 3243 |

## Not covered
- CatIndex and Example did not open in the audit scene (they need state the scene does not set).
- Console in dev's state and Largest text on small phones are not sizes the nightly gate runs; issue 3235's thread filed that.
- Nothing here was seen in Studio or on a real phone. On dev: finish a wash on a phone (card in the middle, Next cat steady), open Upgrade then Supplies and Quests then CatPass (one frame), and Suds's tips on a TV.
