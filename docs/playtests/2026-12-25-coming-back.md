# Coming back the next day and later on live 118, 2026-12-25

Issue 4446. Overnight check Derek asked for on 2026-12-24, done in the cloud with no Studio. The real server code of live 118 (`90546232`) ran with live's switches, then main (`15fc2cc4`), with players who leave and come back after seconds, hours, a day and nine days. The first seconds on screen ran with the real client code. Live was not touched.

## Summary

- Three bugs found, the same on live 118 and main. None loses a save or takes coins. All fixed on dev behind off switches in one PR; none is in live 118.
- Everything else a returning player meets is right, and no window opens by itself.

| Issue | What was wrong | Switch |
|---|---|---|
| 4450 | The come back tomorrow crate counted days in UTC. A player who first joined on a US evening and came back the next day got no crate until the day after, although the Tomorrow card promised it | `returnOwnDay` |
| 4447 | Leaving with a long build and an expedition that ends first sent no phone message at all on live, which has no text for the expedition message | `notifySure` |
| 4448 | The "+1,240 while away" line ran its time behind the loading screen, and pressing Skip ended it unseen. The coins were paid | `awaySeen` |

4450 matters most while ads run: an evening player in the US is exactly who it missed. In 60 first and second joins over five time zones, 7 got no crate the next day; with the switch on, none.

## Run on the server

| What | Result |
|---|---|
| Daily gift, five daily goals, play gifts: 11 time zones, 154 visits from minutes to nine days apart, some through midnight in game | one gift a day at the player's own midnight, missed days lose nothing, goals not drawn again on the same day |
| Coins earned while away: 55 cases, none to all helpers, 5 seconds to nine days | equal to the rate the leave screen shows, nothing under a minute, at most one day's worth, never paid twice on a quick second join |
| Builds that ended while away, 28 cases | wait for the player's tap; the ones not done still run |
| Expeditions that ended while away, all four lengths | wait for the tap, pay once, pets come home; not a second early |
| Lucky Hour and worn pets | Lucky Hour stands still while away; pets keep their places |
| Phone messages for players who left, three days, nine kinds of leaving | right time, at most one a day, except 4447. No daily come back message is sent: it needs `strays`, which is off, and nothing on screen promises it |
| Advent calendar from December 24 to January 3 | door 24 opens until midnight Eastern on December 24, then no door opens or pays. The card says "See you next Christmas!" with no red mark of its own and closes January 3 at 7 PM Eastern |

## What a returning player sees first

Loading screen for about two seconds, then the spa, the goal card, the away coins line at the top and, once per account, the welcome back crate card, which stays until tapped. No window opened in 45 seconds after one day or nine days away; `joincheck` covers the same for four minutes with nearly every client controller.

## Seen and left alone

- A player who first joins after December 24 sees 24 missed advent doors until January 3. Derek chose to show missed doors gray, so nothing was changed.
- The game sends the player's time zone once, five seconds after start. If the very first save takes longer than that, that one visit counts days in UTC. It is put right on the next visit.
- A small notice sent in the same second as the join can pass behind the loading screen. Reward cards stay until tapped, so none of those is lost.

## Not checked here

Roblox delivering a phone message to a real phone, and the video ad before joining: neither runs in the cloud.

The scripts are in the shared folder, `work/4446-coming-back/`.
