# Funnel research notes (2026-12-08)

Short notes in our own words on five public videos about Roblox funnels, analytics and retention.
Full transcripts stay on the PC only (not in this repo). Each file lists the source so anyone can watch the original.

| File | Video |
|---|---|
| roblox-creators-funnel-economy-events-notes.md | Tracking funnel and economy events on Roblox (Roblox Creators) |
| gnomecode-funnel-analytics-notes.md | How to Boost your Game using Roblox Funnel Analytics (GnomeCode) |
| royaldev-funnels-guide-notes.md | The ONLY Roblox Funnels Guide You'll Ever Need (RoyalDev) |
| rdc2025-analytics-experimentation-notes.md | How Top Studios Use Analytics and Experimentation to Grow (RDC 2025) |
| rdc2025-retention-playbook-notes.md | The Retention Playbook: Turning Players into Fans (RDC 2025) |

## What this means for Clean a Cat

- Log step 1 (join) ourselves. Roblox does not log it.
- Keep one onboarding funnel for the first 5 minutes, one step per player action, and log on the server.
- Add recurring funnels (shop checkout, tub look purchase) with a funnel session id.
- Log economy events after the save succeeds, with item SKU and transaction type.
- Our players are young: watch for drops at steps that rely on reading. Use pictures.
- Ship changes behind a switch and A/B test them. Wait about two weeks before judging.
- Test thumbnails all the time. Show what the game is (a cat in a tub), not the newest update.
