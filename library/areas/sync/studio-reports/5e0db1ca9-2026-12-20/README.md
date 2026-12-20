# Studio check of tonight's merged work, and the 1080p capture test (2026-12-20)

## Setup
- Place: a local Rojo build of main at 5e0db1ca9 (merge of PR 3610), never saved or published. Studio closed after the run.
- Switches: every switch on except the names in `tools/opencloud/dev-switch-hold.txt`, `cameraClear` and the split tests (a `LiveFlags.resolve` patch in the unsaved copy). Read in play: questTint, epicLilac, warmTheme, takeClose, boardLeave, ringBack, expeditionDesk and hotelExpeditions all on.
- Seeded save (SaveSchema patch in the copy): 60,000 coins, 300 stars, opening done, hotel open (CatHotel built), pets Dragon, Midas, Pearl (Epic) and Starcoat (Uncommon). Spa sign name "Tester Mia".
- Desktop, Studio play area 1502x812. Character moved only with qaWalk (every walk reached by path, no teleports). Mouse clicks and the E key, no real touch.

## Results
| Item | Result | Numbers | Picture |
|---|---|---|---|
| Quests colours, PR 3606 (questTint) | Pass | Today: 3 rows carry the blush gradient FFF6F9 to FBDCE7, 3 picture tiles with the rose rim E58FAE. This week: same look, done rows not seen (none done). | quests-today-blush, quests-week-blush |
| Epic circles, PR 3589 (epicLilac) | Pass | 6 Epic portrait tiles tagged WarmKeep, all #E3C4FF (hue 271, lilac). Uncommon Starcoat stays green. | pets-epic-lilac |
| Take button, PR 3581 (takeClose) | Pass | Flat distance to the counter cat's take box, walking in: hidden at 15.1, 13.5, 11.6, 10.0, 8.6, 7.1; shown at 5.5. Walking out: still shown at 6.3, 7.8, 8.9; hidden at 10.3. Matches show within 7, hide past 9. | take-button-close |
| Hotel check-in desk, PR 3603 (expeditionDesk) | Pass | Desk at the lobby spot (14.6, 23.5), left of the doorway, out of the walkway. Sign reads "Expeditions", prompt "Expeditions" on its PromptSpot, mint ring and paw mat in place, guide cat on the counter. No old door in the lobby wall: the doorway to the spa is open. | hotel-expedition-desk |
| Hotel back windows, PR 3603 | Pass | Two framed windows with glass and curtains on the back wall (glass at x 9.5 and -2.0, height 5.4). | hotel-back-windows |
| What's new board walk-off, PR 3585 (boardLeave) | Pass with note | Look (E) opened What's new; walking away it closed by itself. Last seen open 14.5 studs (flat) from the board, closed on the next check. The rule is 12 studs, checked on a timer, so at walking speed it closes a couple of studs later. | board-open-gift-card |
| Station rings, PR 3610 (ringBack) | Pass | Stands moved back: Pet Stall and Event Booth radius 54.9, Codes 56.5, mailbox 54.4, Advent 57.2. Ring inner rims at radius 42.0 to 42.1 (tan road ends at 41.7). Ring sizes 4.43, 5.19, 5.84, 5.54, 5.84, as specified. Free Pet ring still reaches radius 35.1, onto the road (left to issue 3592, as the PR says). | town-rings-top |

Not merged yet at 02:00 UTC, so not checked: spa ceiling (PR 3616), day and night speed (3620), Winter Bells menus (3613), gacha opening (3617). Outer walls, back hedge and front platform: no PR found yet.

## Things seen on the way (for issues)
1. **Two windows from one stop at the Ideas Board.** Standing at the board's Look spot also puts the player inside the second free gift stand's walk-up ring (TownGift2 at about (42.5, -161.2), 5 studs from where qaWalk stopped). One E press plus the walk-up opened What's new and the Gift card ("Bubble Crate!") on top of each other. Steps: walk to the Ideas Board from the fountain side, press E. Picture: board-open-gift-card.
2. **Guide arrow and Take button on different cats.** With three cats on the counter, the "Take the cat" guide arrow pointed at the front cat while the Take button sat under the middle cat (the one takeSteady picked). Steps: open the spa, wait for three counter cats, walk to about 5 studs from the middle cat. Picture: take-button-close.
3. Console: no game errors. One line three times on load: "ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type".

## 1920x1080 capture test (issue 3567 route 1)
- Windows let the Studio window grow past the screen once (3840x1700, then 2622x1348, where `ViewportSize` read 1920x1080 exactly in Edit). Every later SetWindowPos was held to 1100 tall, and Studio would not move up past the top edge at full height either.
- In the one frame taken while it was taller than the screen, everything below the screen's bottom edge (1080) was black in the window capture, panels and 3D view alike. So the oversized window does not give a real 1080p picture on this PC.
- Best real size: 2204x832 play area (window 2622x1100). 10 s gfxcapture test clip, 30 fps, libx264 crf 14: `check_take.sh --take` said FAIL size 2204x832, WARN not 16:9, ok 30.00 fps, WARN 23% repeated frames (a mostly still scene), NOT READY. The clip stays on the PC.
- Route 2 (Roblox Player fullscreen on dev) is the way to get real 1080p: the player app is installed and the roblox-player link is registered. It joins as Derek's account on his dev save, and driving it needs screen control, which only Derek can allow, or Derek plays the four parts while I record.
