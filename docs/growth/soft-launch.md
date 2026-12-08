# Soft launch: do players like the idea? (Growth-Agent, 2026-12-07)

Derek, 2026-12-07: get a version that plays from start to finish live first, and see whether players like the idea before more work goes into updates. This page has the gate, how players come in, what we measure and how we decide. Promotion steps are in `go-live-checklist.md`. Thresholds come from the benchmark sheet in the library (`library/areas/growth/benchmark-sheet.md`) and were written before any data. This repo is public, so our own player, sales and ad numbers go only to the shared folder and the chat.

## The one question
Do new players who find the game on their own stay, come back and like it? The answer comes from three numbers: average session, D1 return and the like ratio. Everything else explains the why.

## Gate: ready to soft launch
1. Every issue with the `launch-blocker` label is closed. Check the live list with the label search on the Issues page (`is:open label:launch-blocker`), not a copied list. There were 19 open on 2026-12-07.
2. A fresh save on a phone plays start to finish with no help. That means the first wash, the first customer, the first build, the first crate, a goal claimed and a CatPass level, and a rejoin keeps all of it. Use the timed 10 minute run (go-live checklist 0.7) and the dry run (issue 1450). Any first-minute ticket blocks.
3. Only switches that are on in dev and that Derek has played go on live (go-live checklist section 3). Anything half done or on hold stays off.
4. Everything sold has a picture. Crates show their odds before purchase and use the PolicyService gate. `catPassPaid` stays off until its product exists and the receipt fix is on live.
5. The funnels log from the first minute: the `onboardingFunnel` switch is on live, so `onboarding_v1` and `playtime_v1` start clean. Write the publish minute in `docs/devlog.md`, because that is the start minute for every read.
6. The store page is in: icon, thumbnails and the description (go-live checklist section 2).
7. Derek has given the live publish in his own words.

## How players come in (small and cheap first)
- Days 1 to 3: no paid ads. Use the group, share links on Derek's channel (each post needs his go-ahead) and Roblox's free thumbnail test. Read the Home players.
- After that, Derek's three small test campaigns (`launch-plan.md`). Run them only if the Home players show no red flag on session or bounce.
- Give no verdict on fewer than about 300 new players overall, or fewer than 100 in one device group. Under that, say the sample is too small.

## What we measure (Creator Hub, read by device)
| Signal | Red flag | Fine | Good |
|---|---|---|---|
| Average session (Home players) | under 2 min | 5 to 10 min | over 20 min |
| First-play bounce | over 30% | 15 to 30% | under 15% |
| D1 return | under 8% | 8 to 15% | 15% or more (target) |
| D7 return | under 1.5% | 1.5 to 5% | over 5% |
| Like ratio (with vote count) | under 70% | 70 to 85% | 85% or more |
| Thumbnail click rate | under 2% | 3 to 4% | 5% or more |

The why comes from these:
- `onboarding_v1`: find the step that loses the most players. Leave the optional step 10 out of the first session read.
- `playtime_v1`: still playing at 1, 5 and 10 minutes.
- `left_at`: the last step before a first-session leave.
- `window_opened` in the first 5 minutes: there should be none the player did not tap.

Money (payers and spend per player) is read for the record but is not part of the verdict. Those numbers stay in the shared folder.

## When we read
These are timed from the publish minute: +24 hours, D1 (after 2 days), +3 days and D7 (after 8 days). Each read is by device and gives player counts. It goes to Derek in plain words and to the shared folder, never into this repo. The patterns are in the library (`library/areas/growth/scheduled-tasks.md`).

## The verdict at D7 (Derek decides; Growth sends it with one chart)
- **Keep building, weekly updates:** D1 is 10% or more, the average session is 5 minutes or more and the like ratio is 80% or more.
- **Fix the first minute, then test again:** session or bounce is red, but the players who get past the first customer come back. Fix the step the funnel loses most on first, behind a switch.
- **Rethink the idea:** D1 is under 8% and the session is under 5 minutes, even after one round of first-minute fixes.

Template: yes (the method and the gate; the issue numbers are this game's).
