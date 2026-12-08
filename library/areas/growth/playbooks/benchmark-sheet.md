# Playbook: the benchmark sheet (template)

A benchmark is a clean before and after: one start minute, a set of before numbers, lines to beat written in advance and a schedule of reads. Copy this file to `areas/growth/benchmark-sheet.md` and fill it in. Every blank is `____`.

Why: when dozens of changes land in the same days, no single number can be credited to any of them. A benchmark draws one line and reads both sides of it.

## Benchmark start
- **Start minute (UTC and owner's time):** ____
- **What defines it:** the last publish or switch before the owner said the game is ready. If anything changes after, the start moves to that change's minute.
- **Build:** place version ____. Every server on it since ____ (a full restart, if the owner ordered one, or the time the last old server closed).
- **Switches on at the start:** ____
- **Switches off on purpose:** ____
- **Hours to leave out of both sides** (a broken build, an outage): ____

## What we measure, and the lines to beat
Write the "keep going" and "stop" columns before the first read and do not move them.

| Measure | Before | Keep going | Stop | Typical game |
|---|---|---|---|---|
| Come back next day (D1) | ____ | ____ | ____ | ____ |
| Come back a week later (D7) | ____ | ____ | ____ | ____ |
| Minutes per player per day | ____ | ____ | ____ | ____ |
| Still playing at 5 minutes | ____ | ____ | ____ | ____ |
| Home: press play when shown | ____ | ____ | | ____ |
| Home: quit in the first minute | ____ | ____ | | ____ |
| Home: quit between 1 and 3 minutes | ____ | ____ | | ____ |

**Where the "Typical game" column comes from.** Roblox publishes a benchmark beside each of these numbers in Creator Hub: the median for your genre and for experiences with similar players (Analytics pages, and Acquisition > Home recommendations for the three Home rows). They are shown to signed-in creators, differ by genre and move over time, so the column is blank here on purpose. Fill it from your own Creator Hub on the day you start, and write the genre and the date beside it: genre ____, read on ____.

## Before numbers
The last clean stretch before the start: at least three full days, ____ to ____ (UTC).

### Milestones, share of players who joined
| Step | All | Phone | Tablet | Computer | Console |
|---|---|---|---|---|---|
| Joined (count) | ____ | ____ | ____ | ____ | ____ |
| Loaded | ____ | ____ | ____ | ____ | ____ |
| First move | ____ | ____ | ____ | ____ | ____ |
| (each onboarding funnel step) | ____ | ____ | ____ | ____ | ____ |

### Still playing after
| Time | All | Phone | Tablet | Computer | Console |
|---|---|---|---|---|---|
| 30 s | ____ | ____ | ____ | ____ | ____ |
| 1 min | ____ | ____ | ____ | ____ | ____ |
| 2 min | ____ | ____ | ____ | ____ | ____ |
| 3 min | ____ | ____ | ____ | ____ | ____ |
| 5 min | ____ | ____ | ____ | ____ | ____ |
| 10 min | ____ | ____ | ____ | ____ | ____ |
| 30 min | ____ | ____ | ____ | ____ | ____ |

## What is not comparable
List anything that makes a number jump for a reason that is not the thing being tested: a step that was removed, a cost that was cut by design, a change in the ad mix. Judge on the steps that mean the same thing on both sides.

## Reads after the start
1. Start + 24 hours: the funnels by device and the playtime marks.
2. Start + 2 days: the first D1.
3. Start + 3 days: three full days, to match the before window.
4. Start + 8 days: the first D7.
5. The decision read: date ____ (see `go-no-go.md`).

Each read adds one line here: date, the headline numbers, what changed.

## To keep it clean
- After the start, every switch change, publish and restart gets its minute logged here.
- No A/B splits during the benchmark unless the owner asks.
- A change that lands after the start is named in every read it could touch.
- Servers started before a publish keep the old build until they close. Treat the first hours after the start as a mix and read from the first full day.

## Standing goals
Goals the owner set that outlive one benchmark (for example both Home quit numbers under a target). Track them here, not in open issues.

| Goal | Set on | Now | Target |
|---|---|---|---|
| ____ | ____ | ____ | ____ |

## Log
| UTC minute | What changed (switch, publish, restart) | Who |
|---|---|---|
| ____ | ____ | ____ |


### Roblox's 8 Home signals: our read (add to every benchmark; thresholds written before any data)
Roblox ranks Home on these (`library/areas/growth/playbooks/home-recommendations.md`). Judge Home players only, by device (phone, tablet, desktop, console), and give the player count with every number. Thresholds are set now and not moved after data. Lines marked "new" are first set here. No money amounts in any row.
| # | Signal | Creator Hub place (Analytics, Acquisition, Home recommendations tab) | Our own event (`events-spec.md`, funnel `onboarding_v1`) | Red | Fine | Good | Trust it at |
|---|---|---|---|---|---|---|---|
| 1 | Tap rate (play-through) | tap rate vs the genre and similar-players benchmark | none (Roblox side only) | under 2% | 3 to 4% | 5% or more | 1,000 tile views per thumbnail |
| 2 | Quit under 60 s (first play bounce) | first play bounce, under 60 s | joined, loaded, first scrub: a joined with no first scrub in 60 s | over 30% | 15 to 30% | under 15% | 100 Home players per device |
| 3 | Quit 61 to 180 s | first play bounce, 61 to 180 s | first reveal, first photo: a first scrub but no first photo by 180 s (new) | over 25% | 15 to 25% | under 15% | 100 Home players per device |
| 4 | Day 1 return | play days, day 1 | returned next day | under 8% | 8 to 15% | 15% or more | 100 new Home players per day group |
| 5 | Days 2 to 7 and 8 to 28 return | play days, days 2 to 7 and 8 to 28 | none beyond returned next day; read Creator Hub | D7 under 1.5%; D8 to 28 under 0.5% (new) | D7 1.5 to 5%; D8 to 28 0.5 to 2% (new) | D7 over 5%; D8 to 28 over 2% (new) | 300 new Home players per cohort |
| 6 | Playtime per player | playtime per player per day | none; Creator Hub average session | under 2 min | 5 to 10 min | over 20 min | 100 Home players per device |
| 7 | Playing with friends (co-play days) | days played together | none (new: nothing logs it, so read Creator Hub only) | under 3% of players (new) | 3 to 10% (new) | over 10% (new) | 300 Home players |
| 8 | Spending (purchase days) | days with a purchase, share of players | purchase_step with step granted, pack_bought, skip_bought | under 0.5% of players with a purchase day (new) | 0.5 to 2% (new) | over 2% (new) | 300 Home players |

Notes:
- A row with no event of ours is read from Creator Hub only. Do not add events for rows 1, 5 or 7 until a read shows a red flag and the cause is not clear from Creator Hub (keeps logging small).
- Below the trust count, write "too few" and do not act.
- Acquisition data lags about two days; read each signal two days after the day it covers.
- Switch-on minutes: beside every day 1 read, list each switch turned on in the 24 hours before that day's players joined, with its ET minute from the dev log of switches in the filled-in sheet (live minute from the flags run). A day 1 read that spans a switch-on minute is split at that minute or marked "mixed". First-session switches (tutorial, show-how, splits) are listed first.

| Read date (ET) | Signal | Device | Players | Number | Switch-on minutes in the window |
|---|---|---|---|---|---|
| ____ | ____ | ____ | ____ | ____ | ____ |
