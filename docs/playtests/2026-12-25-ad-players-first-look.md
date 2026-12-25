# New players since the ads began, live 118: first look

Issue 4472. Read on the morning of 2026-12-25, about seven hours after the ads started (2026-12-24, 9:57 PM ET). It follows the live health check (issue 4350) and does not repeat it. This repo is public, so there are words here and no player numbers. Nothing on live was changed.

## Answer

- **Nothing found is broken for new players.** No server crash is flagged since the ads began and the save store answers normally. Roblox has no list of script errors that a cloud thread can read, so small errors cannot be ruled out.
- **Players are arriving.** Many more new players started in these hours than on the days before.
- **The opening works.** No single step from joining to the first customer's wash loses many players.
- **They leave in the first five minutes.** Leaving within the first minute is in the "fine" band of our benchmark sheet. Leaving in minutes one to three is past its red line. The counts are still small, so part of this is chance.
- **The clearest drop is right after the first customer's wash.** Too many players who were paid for one wash never have the first quest counted, though that one wash finishes it.

## What the drop after the first wash can be

The first quest is done with the first customer's cat (`firstTwo`), but it counts only once its Claim is tapped (`questTapClaim`). So the drop mixes two kinds of players: those who left after one wash, and those who stayed and did not tap Claim.

- Among players still there at three minutes, too many had not claimed it. Some of them may simply be slow washers.
- Among players still there at five minutes, almost all had. So nobody seems stuck for good.
- In the code of live 118, the recap card's own "Claim!" points an arrow at the next cat only when no quest is waiting for its Claim (`RecapClaimRules.points`). After the first wash one is waiting, so nothing points at the quest card except its two beats. The guides that do show (the edge arrow of `openArrow`, on in live since 2026-12-22, and the "Take the cat" finger) lead to the next cat instead. Corrected later the same day: this line first said that no arrow shows. An arrow to that Claim is built and held off (issue 4475, switch `firstClaimArrow`).

This is a possible cause, not a proven one. Issue 4475 holds it, to be decided with the numbers below.

## Against the days before the ads

It cannot be compared: too few new players came in the three days before. Live 118 itself is only a few hours older than the ads, so a difference could also come from the build.

## What cannot be seen yet

| Question | Why | When |
|---|---|---|
| What players were doing as they left, where they got stuck | Sessions, joins and our custom events come about a day late | From 2026-12-26 |
| Who came from an ad and who did not | Same delay for where players come from. Our own funnels cannot tell campaigns apart (issue 4363) | From 2026-12-26 |
| Who comes back the next day | The day has not passed | 2026-12-26 and later |
| Crashes, memory and frame rate on phones, players per build | Roblox does not give them for the game yet | Not known |
| Script errors | Not in Roblox's analytics interface | Creator Hub, signed in |
| Which picture or campaign wins | Not judged here, on purpose | 2026-12-27 and 2026-12-29 |

## How it was read

`health.yml` with the new input `since` set to `2026-12-25T02:57`. It compares funnels side by side and prints words only. Steps 15 to 30 of `onboarding_v3` read too high on live 118 (issue 4359), so the first wash was read from `wash_v3` and the quests from `goals_v2`. The lines for the first minute and minutes one to three were in the benchmark sheet before the game had data; the line for a single step (a tenth to look, a fifth is bad) was set for this read, before the funnels were read with it.

Players who had only just joined at the time of the read count as not yet there, which makes every step look a little worse than it is.
