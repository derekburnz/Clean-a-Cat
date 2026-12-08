# Tracking funnel and economy events on Roblox

- Channel: Roblox Creators (two speakers from the Creator Analytics team)
- URL: https://www.youtube.com/watch?v=NFLP-FVv834
- Published: 2024-07-24

## Economy events
- `AnalyticsService:LogEconomyEvent` with flow type (Source or Sink), currency name, amount, ending balance, transaction type and item SKU, plus up to 3 custom fields.
- Pass the transaction type enum's `Name` string.
- Log only after the transaction is saved, so failed saves don't count.
- Dashboard charts: sources vs sinks by category (aim to keep the gap near zero), average wallet balance over time, and a sources and sinks table.
- Only the top 100 item SKUs show by name; the rest are grouped as "other".

## Funnel events
- Two kinds:
  - One-time funnels such as onboarding and progression.
  - Recurring funnels such as shop checkout or item upgrades, which use `LogFunnelStepEvent` with a funnel session id per attempt.
- Onboarding uses `LogOnboardingFunnelStepEvent`.
- Roblox does not log the join for you. Send step 1 yourself.
- A step repeated by one player counts once. Skipped steps are treated as done.
- Filters use custom fields from the first step.
- Log from the server and check the step is real, so exploiters can't fake steps.
- No tutorial yet? Instrument the core loop steps instead.

## Numbers shown
- Example dungeon game funnel: join, pick class, load dungeon, dungeon started, then one step per room.
- About 21% dropped at room 2.
- By age: 13 and over dropped about 21%; 12 and under about 23%. The takeaway was that younger players may need visual rather than text instructions.
- Breakdowns are available by age, gender, platform, OS and custom fields.
- Fixing onboarding lifts D1 retention and session time, which feed discovery.

## Quotes
- None kept.
