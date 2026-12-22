# Audit of Derek's asks since live 95 (2026-12-16 to 2026-12-22)

Issue 4002. Written 2026-12-22, 5:50 PM ET, from main 1136cfe4. Read only: no code, switch or live change was made by this audit.

Derek's words that started it (2026-12-22, 5:18 PM ET): "MAKE SURE EVERYTHING I SAY IS MADE INTO AN ISSUE", "tons of stuff i mentioned were not completed unless their not on rn for dev", "go back through all my messages today and make sure they were all done or made into issues to be done and are finished properly and on dev and live on the same version".

## How it was checked

- Every message Derek wrote in the coordinator chat from 2026-12-16 7:47 AM ET to 2026-12-22 5:37 PM ET was read (about 500 messages) and matched to an issue by his quoted words.
- Each issue was matched to its merged pull requests and its switches.
- Dev and live switch state: `flags.yml` compare, show and new-show with target dev, 5:22 PM ET (runs 51185223325, 51185571122, 51185371488).
- Which merges are in live's code: the live publish of version 105 (commit eed794a2).
- Also read: the bug hunt checklist (issue 3699, all 165 of its switches are on in dev), the vault preference pages, project memory's parked list.

## Result in short

- **Issues:** 340 of his asks since 2026-12-16 have an issue with his words. No ask from today is without an issue. 87 issues carry today's words.
- **Dev:** 300 of the 340 are merged and on in dev. No finished switch was found off in dev without a recorded reason, so none was turned on.
- **Live:** 276 are in live's code with their switch on. 24 are merged but wait for the second live push (issue 3996). 32 are still open.
- **Dev and live are not the same version.** Dev runs main 1136cfe4. Live runs version 105 (commit eed794a2): the first 37 of today's merges. The other 26 merges (list below) and 25 switches are on dev only until the second push, which waits on a red map check (issue 4007, PR 4015).
- **Why it felt unfinished:** two switches were turned off today because they misbehaved (below), 14 of his older asks did not hold in the real game and he had to ask again (table below), and almost every PR says it was never seen in the running game, only in the test scenes.
- **Four gaps had no issue. Filed:** 4028, 4029, 4030, 4031 (below).

## Switch state (5:22 PM ET)

- 1118 switches. 1093 are the same in dev and live.
- **On in dev, not in live (25):** arrowClear, buildName, dayStart, decorInBuild, fuseCheer, gapTidy, looksBare, looksOwned, marketRoom, roofSplit, sceneEach, sceneReal, sceneSure, signClear, slotsFill, smallFit, tabWords, wallpaperOn, washTidy (all wait for the second push), codesTabFirst, crateShop, crateBuyTidy (held "for Derek", see issue 4030), and the dev only test tools starterAlways, ownerTest, figureWatch.
- **On in live, not in dev:** none.
- **Off in dev, finished work:** `hudReady` (issue 3872; emoji stand-ins stayed over the button pictures, off in dev and live since about 5:12 PM ET, fix in issue 3999) and `hudStaged` (issue 3838; it made every join wait about 20 s for the menu buttons, off since about 5:20 PM ET, fix in issue 3997 with switch joinFast). Both are off on purpose and both have a thread. Neither is in `dev-switch-hold.txt`: they stay off because a publish never turns on a switch that was already set by hand.
- **Held off in both on purpose (22):** the list in `games/clean-a-cat/tools/opencloud/dev-switch-hold.txt` (old designs, test tools, split tests, parked live events, coinOffer, eventGachaRobux). `helperRow` is off because off is the layout he asked for (issue 3730).

## Merged but not yet in live's code (26 pull requests)

3876, 3960, 3961, 3965, 3966, 3967, 3968, 3969, 3972, 3973, 3974, 3975, 3976, 3977, 3978, 3981, 3983, 3985, 3986, 3987, 3988, 3990, 3991, 3992, 3993, 3995.

## Gaps found and the issues filed for them

| New issue | Gap | His words |
|---|---|---|
| 4028 | The event start notification can never send. The sender reads only the parked live events list, and live has no message string, so on live the ask is never shown. Switches eventAsk and eventNotify are on in both. | "ask players to turn on notifications for next event in the game sometime throughout min 1-3" (2026-12-16) |
| 4029 | The bug run on his PC was done in the morning. The final tests were not: most of today's 63 merged fixes have not been seen in the running game. | "can you use my pc to do the bug runs and final tests" (2026-12-22 8:50 AM ET) |
| 4030 | He was told at 9:58 AM ET that the codes tab first and paid crate sales go on live with the next push. Live 105 went out without them. | "ok to all for going live from now on" (2026-12-22 9:57 AM ET) |
| 4031 | Menus getting laggier over time: PR 3452 fixed the Quests window only and said Pets, Index and Build were not probed. Nobody did. | "lots of the menus seem to get more laggy overtime so look into that" (2026-12-16 10:23 AM ET) |

## Asks he had to repeat

| Ask | Asked on | Earlier issues | Where it stands |
|---|---|---|---|
| Bow outline and where the bow goes | 12-16, 12-17, 12-21, 12-22 | 3326, 3499, 3736 | 3904 closed: Hints was off in his own settings, he checked |
| Crates window pictures loading in | 12-19, 12-21, 12-22 | 3584, 3649, 3722 | 3874 merged, on dev and live, not yet seen in the real game |
| Packs at 199 Robux | 12-16, 12-17, 12-22 | 3389 (dev prices only) | 3998 open, PR 4018 in review |
| Cat Hotel right after Spa Level 2 | 12-16, 12-22 | 3368 | 4000 open |
| Tool upgrades cost more, maxed tools shown | 12-16, 12-22 | 3362 | 4013 and 4014 open |
| Wash dirty or muddy cats goal stuck | 12-16, 12-22 | 3369 | 4009 open |
| Builder stuck, second builder | 12-16, 12-21, 12-22 | 3349, 3725 | 4016 open |
| Cat turns when the front is clean | 12-21, 12-22 | 3788 | 4019 and 4020 open |
| Goal card lined up at the right | 12-17, 12-22 | 3531 | 4004 open |
| Index scroll bar | 12-17, 12-22 | 3513 | 4003 open |
| Index top row boxes | 12-22 twice | 3931 (narrow reading: only the finished boxes) | 4001 open |
| Advent doors | 12-19, 12-21, 12-22 | 3578, 3579, 3802 | 4008 open |
| Back to spa button | 12-21, 12-22 twice | 3767, 3885 | 4005 open |
| Build finish camera in walls | 12-21, 12-22 | 3725 | 3944, 3979, 3980, 3994 merged, wait for the second push |
| Empty space in menus | 12-16, 12-19, 12-21, 12-22 | 3595, 3646, 3764 | 3895 open (Pets cards part left) |
| Slow join and loading screen | 12-17, 12-21, 12-22 | 3547, 3718 | 3997 open |
| Menu buttons empty on join | 12-22 twice | 3872 (hudReady, now off) | 3999 open |
| Take button | 12-16, 12-17, 12-19, 12-21 | 3296, 3491, 3568, 3629, 3732 | not reported again on 12-22 |
| CatPass lag on open | 12-16, 12-17, 12-19, 12-21 | 3376, 3520, 3601, 3762 | not reported again on 12-22 |

## Asks handled without their own issue

- 2026-12-16: a town gift vanishing for other players once someone steps on it, gifts with no "!" once the day's gifts are done, crates that could not be picked up: all inside PR 3396. Text with doubled dots on the letter i: PR 3350. "2nd builder pass build seems buggy and delayed": answered "with the builder work", now issue 4016.
- 2026-12-22: "hints setting was off have it on by default": Hints is already on by default for new players, so no change. "make sure to make game name obvious in descriptions of videos": handled in the videos thread (issue 3870).
- Calls about how we work (models, threads, pushing live, store text, video uploads) were answered in chat and saved to the vault or memory, not filed.

## Today's asks (2026-12-22)

"On live" reads: yes (in version 105 with its switch on), waits for the second push, not yet (issue open), in review (a PR is open).

| Issue | Ask | Issue state | Merged PR | Switch | On dev | On live |
|---|---|---|---|---|---|---|
| 3870 | Simple animated videos for the social accounts, first three drafts | open | none | none | not yet | not yet |
| 3871 | Fix the lag when claiming the 7 day reward at the spa board | closed | 3903 | treatsSnappy | yes | yes |
| 3872 | Stop HUD buttons loading in empty, drop the second friends icon | closed | 3925 | hudReady, oneInvite | switch off: hudReady | switch off: hudReady |
| 3873 | Trim pet buffs by rarity and keep Fuse off the buff lines | closed | 3950 | petTrim, petTileClear | yes | yes |
| 3874 | Open the Crates window with every picture already in | closed | 3923 | shelfWhole | yes | yes |
| 3875 | Hide cat bubbles outside the spa | closed | 3908 | tagInside, tagLevel | yes | yes |
| 3877 | Fix the goal card's Go doing nothing on touch | closed | 3938 | goalTouch | yes | yes |
| 3878 | Show the Spa button home while a cat waits at the counter | not planned | none | none | not planned | not planned |
| 3879 | Hold the Winter Bells intro until the wash results close | closed | 3930 | introAfterRecap | yes | yes |
| 3880 | Show the helpers in the Pets window on a small phone | closed | 3991 | slotsFill | yes | waits for the second push |
| 3881 | Stop the size loop error when the Christmas Pass opens on PC | closed | 3932 | none | yes | yes |
| 3882 | Clean up the gamepad button pictures and the View button's first pick | closed | 3929 | padClear | yes | yes |
| 3883 | Keep the tab row in one place on every tab | closed | 3968 | none | yes | waits for the second push |
| 3884 | Keep the yellow arrows off paid buttons and off words | closed | 3988 | arrowClear | yes | waits for the second push |
| 3885 | Show the Spa button in town while a customer waits | closed | 3917 | homeDoorCat | yes | yes |
| 3886 | Add a celebration when pets fuse | closed | 3993 | fuseCheer | yes | waits for the second push |
| 3887 | Make the Travelling Stall readable on a small phone | closed | 3973 | marketRoom | yes | waits for the second push |
| 3888 | Fit five windows on a small phone: Gifts, Index, Quests, Shop, Christmas Pass | closed | 3961 | smallFit | yes | waits for the second push |
| 3889 | Give the feedback choices pictures | closed | 3902, 3951 | feedbackPics | yes | yes |
| 3890 | Fix wrong and mismatched words: Royal Crate day, Spa Level, end date, free roll | closed | 3949 | rightWords | yes | yes |
| 3891 | Sort What's new by date, Advent calendar not at the top | closed | 3914 | boardRead | yes | yes |
| 3892 | Fix the crate popups: right crate, right time, solid card, no blank picture | closed | 3947 | popRight | yes | yes |
| 3893 | Fix the wash screen's small faults: blank Dry picture, pale bow, Give up, quest coins | closed | 3978 | washTidy | yes | waits for the second push |
| 3894 | Tidy the town signs: off the HUD, same names as their windows | closed | 3975 | signClear | yes | waits for the second push |
| 3895 | Tidy big screens: empty gaps, and Spa decor cards that look locked | open | 3983 | gapTidy | yes (part, issue still open) | waits for the second push |
| 3896 | Bring the checkmark in sooner on presents around the map | closed | 3952 | giftTick | yes | yes |
| 3897 | Winter Bells window opens with no lag the first time | closed | 3943 | boothKeep, rollNow | yes | yes |
| 3898 | Snow Globe rolls on one tap, no confirm | closed | 3943 | rollNow, boothKeep | yes | yes |
| 3899 | Fill the Shop Packs tab with preview pictures of each pack | closed | 3935, 3937, 3966 | packPreview | yes | waits for the second push |
| 3900 | Move the spa Christmas tree out of the walkway | closed | 3915 | treeAside | yes | yes |
| 3901 | Photo step: print out of the camera's back, score card slightly faster | closed | 3955 | cardSooner, printBack | yes | yes |
| 3904 | Show the bow highlight and its spot on the cat even with Hints off | not planned | none | none | not planned | not planned |
| 3905 | Put the perfume spray before the bow and make its start clear | closed | 3963 | sprayFirst, tapArrow | yes | yes |
| 3906 | Remove the CatPass new level pop up | closed | 3916 | passQuiet | yes | yes |
| 3907 | Show expedition pets playing in the Cat Hotel until their run is done | closed | 3926 | crewPlay | yes | yes |
| 3909 | Make the expedition desk cat look like an adventurer | closed | 3927 | expeditionGuide | yes | yes |
| 3910 | Show Quests Claim all even for one reward | closed | 3941 | questClaimOne | yes | yes |
| 3911 | Keep the cat bubbles over the counter all at one height | closed | 3908 | tagInside, tagLevel | yes | yes |
| 3918 | Wash arrows over the bow and camera: better look, always gone when the step ends | closed | 3963 | tapArrow, sprayFirst | yes | yes |
| 3919 | Fix pet slots left empty after fusing | closed | 3945 | fuseSlots | yes | yes |
| 3920 | Remove the worn looks line from the Looks window | closed | 3965 | looksBare, looksOwned | yes | waits for the second push |
| 3921 | Show only owned looks in the Looks window | closed | 3965 | looksOwned, looksBare | yes | waits for the second push |
| 3922 | Put a short word on each Upgrades tab | closed | 3968 | tabWords | yes | waits for the second push |
| 3924 | Split wallpaper and roof decor into two looks | closed | 3960, 3964 | roofSplit | yes | waits for the second push |
| 3928 | Show a helper's second pet beside the first in Helpers | closed | 3959 | helperPetTwo | yes | yes |
| 3931 | Remove finished "all done" goal boxes from the Index | closed | 3953 | indexDoneGone | yes | yes |
| 3934 | Stop seated owners holding a second crate | closed | 3946 | oneCrate | yes | yes |
| 3936 | Drop the empty pink block on notice bubbles with no picture | closed | 3957 | toastPlain | yes | yes |
| 3939 | Rename the Upgrade button and menu to Build | closed | 3968 | buildName | yes | waits for the second push |
| 3940 | Fold the Decor section of the Build window into Buildings | closed | 3968 | decorInBuild | yes | waits for the second push |
| 3942 | Rename the Pet Stall to Market | closed | 3956 | none | yes | yes |
| 3944 | Fix build finish camera ending up in walls: QA every build and level | closed | 3977 | sceneSure | yes | waits for the second push |
| 3948 | Add a quick top banner when a new event starts | closed | 3967 | dayStart | yes | waits for the second push |
| 3962 | Wall the old second back doorway into the spa models, everywhere | closed | 3972, 3987 | none | yes | waits for the second push |
| 3970 | Remove the dead code that painted the old VIP doorway wall piece (wallFill) | closed | 3987 | none | yes | waits for the second push |
| 3971 | Render the Royal and Stylish pack spa pictures again with the smooth back wall | closed | 3974, 3976 | packPreview | yes | waits for the second push |
| 3979 | Show what the player really gets when a tub build finishes | closed | 3986 | sceneReal | yes | waits for the second push |
| 3980 | Give a finish scene to the builds that have none | closed | 3992 | sceneEach | yes | waits for the second push |
| 3994 | Bubble Wallpaper goes on the walls by itself when its build finishes | closed | 3995 | wallpaperOn | yes | waits for the second push |
| 3996 | Push today's fixes to live (2026-12-22 evening) | open | in review: 4015 | none | in review | in review |
| 3997 | Fix slow join: loading screen takes forever and menu buttons show 20 s late | open | none | none | not yet | not yet |
| 3998 | Set all packs to 199 Robux and sell the missing two on live | open | in review: 4018 | looksPacks, petAccessories, accessoryPacks | in review | in review |
| 3999 | Fix emoji stand-ins stuck over the menu button pictures on dev (hudReady) | open | none | hudReady | not yet | not yet |
| 4000 | Unlock the Cat Hotel at Spa Level 2, not after the Third Tub | open | none | none | not yet | not yet |
| 4001 | Remove the goal boxes from the top row of the Index | open | none | none | not yet | not yet |
| 4002 | Audit Derek's asks since live 95 against dev and live | open | none | none | not yet | not yet |
| 4003 | Give the Index the same scroll bar as the other windows | open | none | none | not yet | not yet |
| 4005 | Hide the Spa button while a menu is open and rename it Teleport Spa | open | none | none | not yet | not yet |
| 4006 | Make the crate Open button smaller so it clears the % button | open | none | none | not yet | not yet |
| 4007 | Full check red: map check still expects the old second back doorway | open | in review: 4015 | none | in review | in review |
| 4008 | Fix advent doors highlighted before their day | open | none | none | not yet | not yet |
| 4009 | Fix the wash 2 muddy cats goal stuck on 1/2 | open | none | none | not yet | not yet |
| 4010 | Add a goals funnel: see which goal players stop at | open | in review: 4025 | none | in review | in review |
| 4011 | Stop the wash camera moving to the side on a click | open | none | none | not yet | not yet |
| 4012 | Remove the lag on a helper's Level up | open | none | none | not yet | not yet |
| 4013 | Keep maxed tools and the bow showing in the Tools tab | open | none | none | not yet | not yet |
| 4014 | Make tool upgrades cost more, later levels most | open | none | none | not yet | not yet |
| 4016 | Fix the second builder standing stuck beside the first | open | none | none | not yet | not yet |
| 4017 | Spa decor Shop: show wallpaper prices red when coins are short | open | none | none | not yet | not yet |
| 4019 | Fix the cat not turning in the scrub when the front is clean | open | none | none | not yet | not yet |
| 4020 | Make the cat turn while brushing too | open | none | none | not yet | not yet |
| 4021 | Play an upbeat song during the wash | open | in review: 4027 | none | in review | in review |
| 4022 | Remove the Index stamp pop ups | open | in review: 4026 | none | in review | in review |
| 4023 | Make in progress builds more obvious in the Build window | open | none | none | not yet | not yet |
| 4024 | Make the open crates goal 1 crate and point at Pets only with a crate | open | none | none | not yet | not yet |
| 4029 | Final test run on the PC: see every 2026-12-22 fix working on dev, then live | open | none | none | not yet | not yet |
| 4030 | Turn on codes tab first and paid crate sales on live, as Derek was told | open | none | none | not yet | not yet |


## Asks of 2026-12-21

| Issue | Ask | Issue state | Merged PR | Switch | On dev | On live |
|---|---|---|---|---|---|---|
| 3719 | Expedition board: backpack for free crews, Auto fill button | closed | 3754 | expeditionBoard | yes | yes |
| 3720 | Expedition Desk ring opens the Expeditions window on walk-up | closed | 3737 | expeditionRing | yes | yes |
| 3721 | Cat Hotel lobby: clear decor in front of Expedition Desk, remove old desk area | closed | 3737 | expeditionRing | yes | yes |
| 3722 | Crates window shows blank for a second on open | closed | 3731 | shelfShow | yes | yes |
| 3723 | Fix lag spike on Looks tab switch | closed | 3799 | looksSwap | yes | yes |
| 3724 | Move Spa decor to its own Upgrades tab | closed | 3826 | spaDecorTab | yes | yes |
| 3725 | Smooth the builder finish scene, ground him, fit his site, clear the camera | closed | 3744 | none | yes | yes |
| 3726 | Treats board present inside the wall and pink squares on its cards | closed | 3733 | treatsTidy | yes | yes |
| 3727 | Pave all lawns and give an empty spa's back wall one door | closed | 3740 | emptyWalls | yes | yes |
| 3729 | Tub look upgrades instant, no timer bar; Supplies chip says Using | closed | 3747 | tubNow, supplyUsing | yes | yes |
| 3730 | Helper tubs back along the back wall (helperRow off) | closed | 3738 | helperRow | switch off: helperRow | switch off: helperRow |
| 3732 | Take button sticks to the last cat, not the one in front | closed | 3748 | takeFace, takeSteady | yes | yes |
| 3734 | Hide the goal card once the fixed goals are done (goalEnd) | closed | 3795 | goalEnd, barRound | yes | yes |
| 3735 | Wash recap: lone last coin row stays on its side, not centred | closed | 3775 | recapLoneLeft | yes | yes |
| 3736 | Fix bow outline and arrow, dryer and perfume on both sides, dryer bar picture | closed | 3749 | toolSides, dryBadge, bowPoint | yes | yes |
| 3739 | Waiting customers leave through the door and fade out | closed | 3763 | doorLeave, doorWalk | yes | yes |
| 3741 | Smooth crate roll start, one reveal, sound and rarer pet effects | closed | 3813 | crateFlow | yes | yes |
| 3742 | Opening tip pill lip too big and E key on phone prompts | closed | 3779 | tipLip, touchKey | yes | yes |
| 3743 | Keep cat face bubbles steady when the cat stands or lies down | closed | 3755 | tagSteady, crateLateOut | yes | yes |
| 3745 | Fill spa wallpapers to the ceiling, behind decor | closed | 3758 | paperBehind, counterLooks | yes | yes |
| 3746 | Roblox player list covers the top right buttons on join | closed | 3756 | listOff | yes | yes |
| 3750 | Winter Bells daily gift button green, not red | closed | 3782 | giftGreen | yes | yes |
| 3751 | No cap on Snow Crate buys at the Winter Bells booth | closed | 3782 | snowNoCap | yes | yes |
| 3752 | One free Snow Globe roll on first Winter Bells visit, red ! on Open | closed | 3782 | globeGift | yes | yes |
| 3753 | Snow Globe window: pity wording, no results row, shard shop up on beige | closed | 3782 | globeTidy | yes | yes |
| 3757 | Trim Travelling Stall cards, odds one tap away, kit % off | closed | 3819 | stallTrim | yes | yes |
| 3759 | Bells +N pop beside the coin pill, a little bigger | closed | 3801 | bellBeside | yes | yes |
| 3761 | Legendary pets clearly the best, each rarity beats the one below (rarityLadder) | closed | 3772 | rarityLadder, bestAlways, youFace | yes | yes |
| 3762 | CatPass shakes and pictures load in when opened from the Shop | closed | 3794 | passSteady, passPageOwn | yes | yes |
| 3764 | Build window: few upgrades left sit at the top, no blank band | closed | 3747, 3829 | buildTop | yes | yes |
| 3765 | Show only the group gift crate at the free pet stand | closed | 3791 | freePetSolo | yes | yes |
| 3766 | Make the flicker check test the whole overlap | closed | 3833 | none | yes | yes |
| 3767 | Clear Spa button home when far from the spa | closed | 3789 | homeFar | yes | yes |
| 3768 | Wear spa decor pieces together, one per slot | closed | 3826, 3827 | spaDecorTab, wearSlots | yes | yes |
| 3769 | Gingerbread counter dresses the whole counter | closed | 3758 | paperBehind, counterLooks | yes | yes |
| 3770 | Wash recap: satisfying Claim, coins fly into the balance | closed | 3797 | claimCoins | yes | yes |
| 3771 | Let players jump over their own counter (no invisible barrier) | closed | 3781 | counterHop, counterJump | yes | yes |
| 3773 | Equip best button always says Equip Best, flashes Best on when tapped (bestAlways) | closed | 3772 | bestAlways, rarityLadder, youFace | yes | yes |
| 3774 | Snow Globe roll fails after walking away with the window open | closed | 3782 | rollAnywhere | yes | yes |
| 3777 | Paw picture only for expedition difficulty; clear pictures elsewhere (pawLess) | closed | 3786, 3816, 3825 | pawLess | yes | yes |
| 3780 | Quests: Claim all in the tab row, Quests "!", tighter rows, 5 dailies | closed | 3817 | questClaimRow, questTight, dailyFive | yes | yes |
| 3783 | Add a reset save button for players in Settings | closed | 3821 | resetAnyone | yes | yes |
| 3784 | Cat face bubble over an empty counter mat after join | closed | 3755 | crateLateOut, tagSteady | yes | yes |
| 3787 | Make dirt clearly show on lightly dirty cats | closed | 3814 | lowDirt | yes | yes |
| 3792 | Check squished game picture in the favourite pop-up | closed | none | none | no code change | no code change |
| 3793 | Pets window You circle shows the player's own avatar (youFace) | closed | 3772 | youFace, rarityLadder, bestAlways | yes | yes |
| 3798 | Hire helper step: arrow to Helpers then Hire, no Take the cat finger (hireLead) | closed | 3805 | hireLead | yes | yes |
| 3800 | Remove the 1 and 2 numbers on the free pet card | closed | 3791 | freePetSolo | yes | yes |
| 3802 | Advent: only today's door can be claimed | closed | 3811 | adventToday | yes | yes |
| 3803 | Starter Pack Featured card shows its items and the saving (starterHero) | closed | 3824 | starterHero | yes | yes |
| 3804 | Fewer wash steps for less dirty cats (dry, claws, perfume by dirt level) | closed | 3812 | dirtSteps | yes | yes |
| 3806 | Take the cat tip stops repeating after the first goal (takeQuiet) | closed | 3815 | takeQuiet, doneClose | yes | yes |
| 3807 | Goal done in a window closes it (doneClose) | closed | 3815 | doneClose, takeQuiet | yes | yes |
| 3808 | Build window top Finish now works on the first tap | closed | 3747 | finishOneTap | yes | yes |
| 3809 | Fix Looks window too high on a tab switch on PC | closed | 3841 | underBar | yes | yes |
| 3810 | Goal gift opens a real gift; town gift roll lands smoothly | closed | 3818 | goalGiftOpen, giftLand | yes | yes |
| 3820 | Wash Kit 25 Shampoo and 25 Soap so it is a real deal (washKitMore) | closed | 3823 | washKitMore | yes | yes |
| 3830 | QA all menus and systems after the 2026-12-21 bug hunt | closed | 3843, 3853 | none | yes | yes |
| 3834 | Rework the phone quick menu, move 2x money and Starter Pack to the right, new 2x picture | closed | 3846 | phoneMenu | yes | yes |
| 3835 | Spa decor shows only owned decor | closed | 3847, 3855 | decorOwned | yes | yes |
| 3837 | Point the opening arrow at the counter cat and the tub | closed | 3844 | openArrow | yes | yes |
| 3838 | Reveal the HUD buttons one by one in the first session | closed | 3848 | hudStaged | switch off: hudStaged | switch off: hudStaged |
| 3839 | Add pictures to the world prompt pills | closed | 3842 | promptIcons | yes | yes |
| 3840 | Give the sound-only hints a picture | closed | 3845 | quietHints | yes | yes |
| 3861 | QA round 12: whole game, live's switch state and server read | closed | 3863, 3867 | none | yes | yes |


## Asks of 2026-12-20

| Issue | Ask | Issue state | Merged PR | Switch | On dev | On live |
|---|---|---|---|---|---|---|
| 3665 | Back wall: walled-in VIP doorway keeps mint wainscot under solid walls and looks | closed | 3667 | none | yes | yes |
| 3666 | Store video finish script undershoots 15 Mbps | closed | 3681 | none | yes | yes |
| 3668 | Copied skills behind upstream: roblox-skills, studs, unslop | closed | 3673 | none | yes | yes |
| 3670 | PC Sync session: send finished videos to the project Library or thread | closed | 3677 | none | yes | yes |
| 3671 | Reshoot the approved store page video in true 1080p | closed | none | none | no code change | no code change |
| 3672 | Library structure cleanup: group past work, fix pointers | closed | 3674 | none | yes | yes |
| 3675 | Stray heart on cats' faces while washing | closed | 3676 | heartGone, fussyCat, hiddenMarks | yes | yes |
| 3682 | Review Derek's three video links and save what is useful | closed | 3683 | none | yes | yes |
| 3684 | Make the first scrub and first goal bar louder (firstLoud) | closed | 3694 | firstLoud | yes | yes |
| 3685 | First minute pass on a phone with sound off | closed | 3836, 3842 | promptIcons | yes | yes |
| 3686 | Read HyperFrames and route the video reading methods to tools.md | closed | 3687 | none | yes | yes |
| 3688 | Hotel cats walk and do varied things, no teleport or bounce | closed | 3693 | hotelLife, hotelStroll | yes | yes |
| 3689 | Make the Cat Hotel back windows really see-through | closed | 3692 | none | yes | yes |
| 3695 | UI gate: 50 minute limit for the five two-size machines | closed | 3696 | none | yes | yes |
| 3699 | Live bug hunt checklist: fixes on live since Dec 16 | closed | 3701 | none | yes | yes |
| 3700 | Remove the pennant strings from the spa side walls | closed | 3705 | none | yes | yes |
| 3702 | Fast per-PR screen check: UI gate scenes picked from the diff | closed | 3709 | none | yes | yes |
| 3704 | Run the live bug hunt checklist in Studio | closed | none | none | no code change | no code change |


## Asks of 2026-12-19

| Issue | Ask | Issue state | Merged PR | Switch | On dev | On live |
|---|---|---|---|---|---|---|
| 3565 | Deep QA of merges since PR 3212 | closed | 3566, 3631 | none | yes | yes |
| 3567 | Record a straight gameplay store page video Roblox accepts | closed | 3570, 3577 | none | yes | yes |
| 3568 | Take button shows only right by the counter cat (takeClose) | closed | 3581 | takeClose | yes | yes |
| 3569 | Close What's new window when walking away from the board | closed | 3585 | boardLeave | yes | yes |
| 3571 | Rework the expeditions menu like mobile expedition boards | closed | 3621 | expeditionBoard, hotelExpeditions | yes | yes |
| 3572 | Make expedition bow rewards honest when every bow is owned | closed | 3621 | hotelExpeditions, expeditionBoard | yes | yes |
| 3573 | Rework the hotel Expedition Desk into a clear check-in area | closed | 3603 | expeditionDesk, hotelExpeditions | yes | yes |
| 3575 | Make the hotel's back windows real see-through windows | closed | 3603 | expeditionDesk | yes | yes |
| 3576 | Travelling Stall: 5 minute restock stock, clearer item cards, crates and Decor Crate | closed | 3604 | stallStock, decorCrates | yes | yes |
| 3579 | Hide advent prizes until the door is opened | closed | 3618 | adventHidden | yes | yes |
| 3580 | Shop: remove the Boosts and Crates tabs | closed | 3586 | shopTrim | yes | yes |
| 3582 | Decor Crates players hold and open | closed | 3604 | decorCrates, stallStock | yes | yes |
| 3584 | Crates window opens with its pictures popping in | closed | 3609 | shelfReady, crateShelf | yes | yes |
| 3587 | Make the Winter Bells and Snow Globe menus clear | closed | 3613 | eventClear | yes | yes |
| 3588 | Snow Globe opening animation that shows clearly what you got | closed | 3617 | globeOpen | yes | yes |
| 3590 | Vault: fold in Derek's 2026-12-19 evening corrections | closed | 3596 | none | yes | yes |
| 3591 | Quests rows: colours that sit with the pink window | closed | 3606 | questTint | yes | yes |
| 3593 | Ring check: walk onto and off every station ring in the cloud | closed | 3657 | none | yes | yes |
| 3594 | UI gate: catch windows that load in view or show big empty space | closed | 3632, 3645 | none | yes | yes |
| 3595 | Fill empty space in Daily and Gifts tabs | closed | 3625 | tabFill | yes | yes |
| 3597 | Index Claim all at the top right, not its own row | closed | 3611 | claimAllTop | yes | yes |
| 3598 | Pull town station circles off the road | closed | 3610 | ringBack | yes | yes |
| 3599 | Redo the free pet card with big gift pictures | closed | 3637 | freePetCard | yes | yes |
| 3600 | Build a new free pet stand that shows the pets it gives | closed | 3637 | freePetStand | yes | yes |
| 3601 | CatPass still laggy and slow to load on open (passKeep) | closed | 3615 | passKeep | yes | yes |
| 3602 | Make the Looks menu clearer and easier to navigate | closed | 3612 | looksEasy | yes | yes |
| 3605 | Slower day and night change between spa and town | closed | 3620 | skySlow | yes | yes |
| 3607 | Raise the spa ceiling so roof decor stays out of the camera | closed | 3616 | none | yes | yes |
| 3608 | Blend the spa outside walls, back and front platform into the town | closed | 3616 | none | yes | yes |
| 3619 | Hotel annex outside takes the worn wall look | closed | 3624 | hotelLooks | yes | yes |
| 3622 | Draw the four expedition theme pictures | closed | 3642, 3643, 3650 | expeditionBoard | yes | yes |
| 3623 | Largest text and TV fits: Advent door counts, badges, pills, Skip, Quests tab row | closed | 3636 | adventLook, skipClean | yes | yes |
| 3630 | Snow Globe opening sounds (globeChime) | closed | 3635 | globeChime | yes | yes |
| 3646 | Remove big empty bands in the remaining windows (emptyspace gate) | closed | 3661 | roomFill | yes | yes |
| 3649 | Preload window pictures after join so windows open complete | closed | 3660 | windowPreload | yes | yes |
| 3663 | Build window with one row of pills: no big empty band on first open | closed | 3664 | roomFill | yes | yes |


## Asks of 2026-12-18

| Issue | Ask | Issue state | Merged PR | Switch | On dev | On live |
|---|---|---|---|---|---|---|
| 3557 | Relayout game menus from Derek's reference designs | closed | 3560 | menuFrame, shopCards, questRows | yes | yes |


## Asks of 2026-12-17

| Issue | Ask | Issue state | Merged PR | Switch | On dev | On live |
|---|---|---|---|---|---|---|
| 3479 | Copied skills behind upstream: blender-skills, studs, unslop | closed | 3482 | none | yes | yes |
| 3489 | Move the Winter Bells event start shown to players to Wed Dec 23 | closed | 3493 | none | yes | yes |
| 3490 | Helpers earned while away line at the top middle on rejoin | closed | 3521 | awayTop | yes | yes |
| 3491 | Pin Take button under the counter cat and hide it when far | closed | 3504, 3556, 3581 | takeNear, takeClose | yes | yes |
| 3492 | Cat face bubbles twice as big (tagBig) | closed | 3497 | tagBig, tagAlways | yes | yes |
| 3494 | Vary waiting customer idles (phone, doze, headphones) | closed | 3522 | waitIdles | yes | yes |
| 3495 | Slower, more satisfying blow dry step (drySlow) | closed | 3508 | drySlow | yes | yes |
| 3496 | Show wash steps only as the side list (oneList) | closed | 3515 | oneList | yes | yes |
| 3498 | Make claw step nails look like real nails | closed | 3514, 3556 | clawNails | yes | yes |
| 3499 | Bow on the table still has no outline you can see | closed | 3509 | bowRim | yes | yes |
| 3500 | Big photo print gone before the wash recap shows | closed | 3542 | printGone | yes | yes |
| 3501 | Wash recap: even, same size coin row boxes | closed | 3539 | recapEven, recapTidy | yes | yes |
| 3502 | Show-how tip on every wash step, first time and after 2 s idle (everyTip) | closed | 3545, 3815 | everyTip, takeQuiet, doneClose | yes | yes |
| 3503 | Recap face pick only picks the cat up, no walk to the tub | closed | 3510 | pickHold, recapPick, nextCatCarry, customerCarry | yes | yes |
| 3505 | Daily rewards: calmer, smaller odds badge | closed | 3524 | oddsSoft | yes | yes |
| 3506 | Make advent calendar rewards varied and bigger | closed | 3534 | adventLook | yes | yes |
| 3507 | Bell side pop waits until the wash recap closes | closed | 3530 | bellWait | yes | yes |
| 3511 | Pets window: pet pictures fit inside bigger circles | closed | 3536, 3541, 3544 | petFit | yes | yes |
| 3512 | Centre Claim all in Quests and add it to Index rewards | closed | 3535 | claimAllMiddle | yes | yes |
| 3513 | Polish the Index rarity legend and scroll bar | closed | 3525 | legendPolish | yes | yes |
| 3517 | Nice! button and other popup buttons show green words on green | closed | 3526 | inkEvery | yes | yes |
| 3518 | Town "!" marks show right outside the spa doors (doorMarks) | closed | 3523 | doorMarks | yes | yes |
| 3519 | Pets window: easier fusing and a Fuse all button | closed | 3537 | fuseAll | yes | yes |
| 3520 | Make the CatPass window open smoothly the first time | closed | 3543 | passOpenSmooth | yes | yes |
| 3527 | Centre station pictures inside their town rings | closed | 3533 | ringFront | yes | yes |
| 3528 | Polish the Play gifts top bar: countdown, next reward, Claim | closed | 3540 | giftTop | yes | yes |
| 3529 | Merge Play gifts, Daily and Advent into one Rewards window; swap Quests and Rewards on the HUD | closed | 3538 | rewardsOne | yes | yes |
| 3531 | Goal card right edge lines up with the coin pill | closed | 3550 | goalEdge | yes | yes |
| 3547 | Loading screen on join while the save loads | closed | 3549 | saveWait | yes | yes |
| 3561 | UI gate order leaks: Pets taps 43.2 px at fire7dev, tab row moves at notchdev | closed | 3562 | none | yes | yes |


## Asks of 2026-12-16

| Issue | Ask | Issue state | Merged PR | Switch | On dev | On live |
|---|---|---|---|---|---|---|
| 3254 | Push dev (ab23a9c) to live and match live switches, 2026-12-16 | closed | 3554 | none | yes | yes |
| 3256 | Research: what to take from the Instagram reel and the pstack repo | closed | none | none | no code change | no code change |
| 3257 | Script the vault checks a script can catch | closed | 3276, 3282 | none | yes | yes |
| 3258 | Add the unslop writing skill for store copy and posts | closed | 3274 | none | yes | yes |
| 3259 | Run through the whole game on a controller | closed | 3277, 3457 | none | yes | yes |
| 3262 | Make the wash playable with a controller stick | closed | 3277 | padWash | yes | yes |
| 3263 | Show controller buttons on windows: B to go back, bumpers for tabs | closed | 3277 | padWindow | yes | yes |
| 3264 | Show a controller how to reach the menu buttons | closed | 3277 | padMenu | yes | yes |
| 3265 | Say Press or Click instead of Tap by device | closed | 3300 | deviceWords | yes | yes |
| 3266 | Audit that every skill, tool and method is routed and stays in use | closed | 3271 | none | yes | yes |
| 3267 | Trial Context Mode to cut thread usage on long tool output | closed | 3272 | none | yes | yes |
| 3268 | Break down top cat and cozy Roblox games' short video ads | closed | 3269 | none | yes | yes |
| 3273 | Save the page video method: skill and cut, music sync and sound effect scripts | closed | 3275 | none | yes | yes |
| 3278 | Fix Settings rows cut off on phones | closed | 3401 | settingsEdges | yes | yes |
| 3279 | Fix sleep Z's on carried and hidden crate cats | closed | 3357 | sleepStill | yes | yes |
| 3280 | Stop the group rewards window resizing while open | closed | 3464 | windowSteady, tabFade | yes | yes |
| 3281 | Replace the special visitor pop up with the star and a first time red mark | closed | 3380 | starOnly | yes | yes |
| 3283 | Restyle the green on green confirm buttons | closed | 3431 | sureClean, shortRed | yes | yes |
| 3284 | Index: rarity legend that jumps the list, and a cat details popout | closed | 3449 | indexLegend | yes | yes |
| 3285 | Redo the loading screen Skip button | closed | 3298 | skipClean, loadingScreen | yes | yes |
| 3286 | Always show the cat face bubbles in the spa, smaller with distance | closed | 3374, 3497 | tagAlways, tagBig | yes | yes |
| 3287 | Daily window: Claim on the Today card and big reward pictures | closed | 3339 | checkinBig | yes | yes |
| 3288 | Replace the build skip gifts on the 7 day Daily card | closed | 3339 | checkinNoSkip | yes | yes |
| 3290 | Move Invite friends into the top bar row and Pets into the left menu | closed | 3442 | inviteTop, petsLeft | yes | yes |
| 3296 | Make the Take cat button easy to tap and see on phones | closed | 3310 | takeButton | yes | yes |
| 3299 | Make the leave screen sell coming back: big next reward and earns offline | closed | 3314 | leaveSell | yes | yes |
| 3301 | Soften the red "!" over town gifts and stands, outside the spa only | closed | 3444 | softMarks | yes | yes |
| 3302 | Say Press or Click on the toasts, prompts and window lines deviceWords missed | closed | 3331 | deviceWords | yes | yes |
| 3303 | Polish the town gift reveal ending | closed | 3396 | giftReveal, giftNoWait | yes | yes |
| 3304 | Fix town gifts that do not open at once | closed | 3396 | giftReveal, giftNoWait | yes | yes |
| 3305 | Fix rinse that does not answer at once and the cat vanishing right after the photo | closed | 3320 | rinseNow, photoStay | yes | yes |
| 3307 | Move the advent calendar and feedback stand out of the walkways (standsAside) | closed | 3341 | standsAside | yes | yes |
| 3308 | Show why Build rows are locked | closed | 3463 | lockWhy | yes | yes |
| 3309 | Fix town stands not opening their windows on walk-up | closed | 3321, 3917 | ringDoorCat, homeDoorCat | yes | yes |
| 3312 | Guarantee a crate or better in the first town gift | closed | 3395 | giftFirst | yes | yes |
| 3313 | Show rotating tips and updates on the loading screen | closed | 3340 | loadingTips, loadingScreen | yes | yes |
| 3315 | Make the What's new board readable without pressing Look | closed | 3434 | boardRead | yes | yes |
| 3317 | Show empty spas with shut doors and a small Empty sign | closed | 3338 | emptyDoors | yes | yes |
| 3318 | Point Go's arrow at the tub once any cat is picked up | closed | 3397 | goTub | yes | yes |
| 3319 | Add a playtime leaderboard in place of Top Washers | closed | 3342 | playBoard, townBoards | yes | yes |
| 3322 | Make the change between a window's tabs smooth | closed | 3464 | tabFade, windowSteady | yes | yes |
| 3323 | Write down Derek's preferences for every area and check PRs against them | closed | 3332 | none | yes | yes |
| 3324 | Show every claw through the water and highlight only the next one | closed | 3360 | clawPick | yes | yes |
| 3325 | Keep the nail clipper in view, facing the claw, with a clip motion | closed | 3360 | clipStay | yes | yes |
| 3326 | Outline the bow to grab and the spot to drag it to | closed | 3360 | bowShow | yes | yes |
| 3327 | Make blow drying a step the player does | closed | 3360 | dryHold | yes | yes |
| 3328 | Aim the perfume bottle, make it follow the pointer and spray only near the cat | closed | 3360 | perfumeNear | yes | yes |
| 3329 | Show a ready build as a ghost and play a builder cutscene on Complete | closed | 3465 | buildScene, spaLevelScene | yes | yes |
| 3330 | Take the photo only on a camera tap, with an arrow and a stand outline | closed | 3360 | photoTap | yes | yes |
| 3333 | Turn the result card's Next cat button into Claim! | closed | 3367 | recapClaim, goalAutoClaim, goalCardFill | yes | yes |
| 3334 | Pay finished goals by themselves with coins flying to the balance | closed | 3367 | goalAutoClaim, recapClaim, goalCardFill | yes | yes |
| 3335 | Redesign the Next goal card: big picture, clear words, full card | closed | 3367 | goalCardFill, recapClaim, goalAutoClaim | yes | yes |
| 3336 | Rework how the foam covers the cat: even, soft, no fixed bare spots, face clear | closed | 3404 | foamWrap, fussyCalm, markPop | yes | yes |
| 3343 | Give the Top Players leaderboard a clock crest | closed | 3359 | playBoard | yes | yes |
| 3344 | Fix helpers returning cats to the counter and the quick put back glitch | closed | 3467 | none | yes | yes |
| 3346 | Open Build at once from the hotel door's See in Build | closed | 3463 | none | yes | yes |
| 3347 | Scrub clears only the mud patch touched | closed | 3408 | scrubSpot | yes | yes |
| 3348 | Redo the level 4 filthy coat as mud patches in the tier style | closed | 3408 | scrubSpot | yes | yes |
| 3349 | Builder hammers at nothing by the board and leaves his toolbox alone | closed | 3481 | builderKit | yes | yes |
| 3351 | Fix the Pets window opening off screen with many pets | closed | 3458 | roomEdge | yes | yes |
| 3352 | Make the Pets window open without a hitch | closed | 3383 | petsQuick | yes | yes |
| 3354 | Trim claws by tapping each one, not by a hold and swipe | closed | 3360 | clawTap | yes | yes |
| 3355 | Bigger Build buttons and Tap to finish on the row | closed | 3463 | rowFinish, bigBuild | yes | yes |
| 3356 | Goal arrow: stop once a build starts, point at ready builds | closed | 3463 | goStarted, readyArrow | yes | yes |
| 3358 | Make spa tier goals clearer and say Level everywhere | closed | 3364 | tierClear | yes | yes |
| 3361 | Fade finished steps out of the wash task list | closed | 3350, 3382 | listTrim, inkCover, phoneList, listStays | yes | yes |
| 3363 | Add a Give up button during washes | closed | 3378 | giveUp | yes | yes |
| 3365 | Add gift, stand and crate goals to Next goal | closed | 3394 | goalVariety | yes | yes |
| 3368 | Goal list: vary the repeats, Cat Hotel right after Spa Level 2, wash goals 5 to 10 with helper washes (goalPace) | closed | 3379 | goalPace | yes | yes |
| 3369 | Bug: goal 'Wash a dirty cat' (13 of 26) never completes (dirtyGoal) | closed | 3379 | dirtyGoal | yes | yes |
| 3370 | Goal list words: Level in place of Tier (goalLevelWord) | closed | 3379 | goalLevelWord | yes | yes |
| 3371 | Join the group to skip the Cat Hotel build wait (hotelGroupSkip) | closed | 3379 | hotelGroupSkip | yes | yes |
| 3372 | Make the can't afford buy buttons a clear red, not pink | closed | 3431 | shortRed, sureClean | yes | yes |
| 3375 | Grey out Play gifts with Come back tomorrow once all are taken | closed | 3451 | giftsTomorrow | yes | yes |
| 3376 | Make the CatPass unlock a banner, use the ticket picture, fix first-open lag | closed | 3405 | passBanner | yes | yes |
| 3377 | Turn the Shop CatPass tab into a sales page | closed | 3405 | passSales | yes | yes |
| 3381 | Re-render the Dirty4 card pictures for the patch style filthy coat | closed | 3454, 3455, 3456 | none | yes | yes |
| 3384 | Make Equip Best in Pets land every pet at once | closed | 3392 | equipBestBatch | yes | yes |
| 3385 | Add owner mode toggle with free skips | closed | 3403 | ownerMode, ownerSpectate | yes | yes |
| 3386 | Add owner spectate in Settings | closed | 3403 | ownerSpectate, ownerMode | yes | yes |
| 3387 | Tidy the Shop passes grid | closed | 3435 | passGrid | yes | yes |
| 3388 | Add info buttons to all passes and packs | closed | 3453 | passInfo | yes | yes |
| 3389 | Lower Stylish and Royal packs to 199 | closed | 3446 | none | yes | yes |
| 3390 | "Hidden mark!" words show half hidden behind the tub | closed | 3404 | foamWrap, fussyCalm, markPop | yes | yes |
| 3391 | Ask players to turn on event notifications in minutes 1 to 3 | closed | 3398, 3423 | eventAsk, eventNotify | yes | yes |
| 3393 | Show a short Event Booth intro the first time bells are earned (bellIntro) | closed | 3409 | bellIntro | yes | yes |
| 3400 | Make legendary visitor cats a bit rarer | closed | 3410 | legendLess | yes | yes |
| 3406 | Add event_next notification string to the notify-key tool | closed | 3411 | none | yes | yes |
| 3407 | Send event start notifications to opted in players | closed | 3411, 3423 | eventNotify | yes | yes |
| 3412 | Helpers' pets stand beside the helper while washing | closed | 3466 | petBeside | yes | yes |
| 3413 | No popup when a helper levels up | closed | 3462 | levelQuiet | yes | yes |
| 3414 | Design pet expeditions for the Cat Hotel | closed | 3422, 3430, 3443 | hotelExpeditions | yes | yes |
| 3415 | Build pet expeditions server and rules | closed | 3430 | hotelExpeditions | yes | yes |
| 3416 | Model the hotel expedition desk and guide | closed | 3443 | hotelExpeditions | yes | yes |
| 3417 | Build the pet expedition window and pet picker | closed | 3443 | hotelExpeditions | yes | yes |
| 3418 | Fix green showing through snow on the town tree | closed | 3428 | none | yes | yes |
| 3419 | Slim down the Mocha cat model | closed | 3427 | none | yes | yes |
| 3425 | Spa Level upgrade: outside camera scene of the spa upgrading (spaLevelScene) | closed | 3465 | spaLevelScene, buildScene | yes | yes |
| 3433 | Stop menus getting laggier over time (leaks) | closed | 3452 | leakQuests | yes | yes |
| 3469 | Research: review Instagram reel DhAp7ClybrS for ideas | closed | 3471 | adHold | yes | yes |
| 3470 | Hold the opening and join timers until the pre-roll ad ends | closed | 3472 | adHold | yes | yes |
| 4028 | Fix the event start notification: it never sends, and live has no message string | open | none | none | not yet | not yet |
| 4031 | Find and fix lag that builds up in Pets, Index and Build over a long session | open | none | none | not yet | not yet |
