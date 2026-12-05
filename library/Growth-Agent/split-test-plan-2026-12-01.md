**PARKED 2026-12-03:** Derek turned off all A/B and split testing. Use this plan later only to look into a specific problem.

# Split test and holdout plan (Growth-Agent, 2026-12-01, for issue 1398)

Marks: CLAIM = my own working, JUDGMENT = my call, nothing here is OFFICIAL or SEEN data about our players.

## Short answer
1. Build the helper (Gameplay), but split only the few bets below. Splitting everything starves every read.
2. The sample size is the limit, not the code. At a 15% day-1 return rate, seeing a lift of 3 points (15 to 18) needs about 2,400 new players per side. A lift of 5 points needs about 900 per side. (CLAIM: the usual two-group test at 95% confidence and 80% power; p about 0.165, n = 2 x 7.84 x p(1-p) / d squared.)
3. So until we know how many new players a day we get, the plan is: test only big bets, give each test a fixed end condition, and never run two at once on the same first-session step.
4. The 1 in 10 holdout (frozen first-session switches for a week) only pays off at roughly 300+ new players a day. Below that it costs 10% of players their improvements and tells us nothing. JUDGMENT: leave the holdout off, build it behind a switch, and turn it on only when the daily count says so.

## Which bets get a split (in order)
| # | Bet | Split | Read | Minimum per side |
|---|---|---|---|---|
| 1 | Starter Pack look: card with the big pet (starterCard + starterPet) against the card with the item strip (starterStrip) | by user id, two groups | pack_offer_shown to pack_offer_tap to purchase; never mix with price changes | 1,500 players who saw the ad (taps are rare) |
| 2 | Clock shown against "New player offer" (starterNoClock) | two groups | same funnel, plus quit in the first 3 minutes | 1,500 who saw the ad |
| 3 | The first minute: wash show-how finger (washShowHow) on against off | two groups | time to first cat finished, quit under 60 s | 900 new players (the effect should be big) |
| 4 | Anything else that changes the tutorial | one at a time, after 1 to 3 finish | D1 only when 2,400 per side is reachable | n/a |

Rules: a group is the user id's last digit (0-4 against 5-9), saved as a player attribute and a funnel field, so every event carries it. The group never changes for a player. Nothing paid is split on price or odds, only on how the offer looks (rules 9 and 10 stay the same in both groups). A test ends when each side reaches its minimum or after 14 days, whichever comes first, and the result is written in docs/decisions.md.

## Skip events (cheap, do first)
Log one event, `scene_skip` with the scene name and seconds watched, on every scene the player can skip. Fields: scene, seconds_in, step_index. In this game that is the first-visit intro and any cutscene or camera-taking moment; each new scene with a Skip button gets the same line. Read: skip share per scene after 100 viewers; a scene skipped by more than half of players is a candidate to shorten or cut (Cat Cafe saw 66 to 79 percent on camera scenes).

## What Gameplay builds (the port)
Split helper (group by user id, attribute, funnel field), the holdout behind its own switch (off), the scene_skip event. All behind a switch, off by default, with the groups visible in the analytics fields.

## What I need to know first
New players per day on live and dev. Until then the sample sizes above show how long each test would take: days = players needed per side x 2 / new players per day.
