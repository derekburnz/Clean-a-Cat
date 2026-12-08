# How Top Studios Use Analytics and Experimentation to Grow (RDC 2025)

- Channel: Roblox
- URL: https://www.youtube.com/watch?v=j6OPA95-1O0
- Published: 2025-09-26
- Speakers: Roblox analytics staff plus leads from Brookhaven, Adopt Me and Tower Defense Simulator

## Main ideas
- Use runtime configs (feature flags) as a remote on/off switch for new features, so a bad release can be turned off in seconds without a server restart.
- Funnels show where players drop. A/B tests show whether a fix works, without being fooled by weekends, holidays or a streamer.
- Small samples give noisy results. Wait for statistical significance before deciding.
- Don't judge on day 1 or 2. Early swings are often novelty. Aim for about 2 weeks.
- Start risky tests on a small group (for example 10%), then ramp.
- Tell players you run tests (update log or Discord). Playtest with players before an experiment.
- Segment results (new vs veteran players, player types). Odd curves can mean bots or alts.
- Test even "obvious" wins: popups might hurt retention for new players.

## Numbers shown
- Example dungeon game: only 33% of players reached the first dungeon. A 50/50 test of a guided onboarding dungeon over 14 days gave D1 retention +37% and session time -2%.
- Brookhaven avatar editor: 10% then 50% then 100% over 28 days with two public playtests. New user playtime +14%, D0 to D7 retention +8.5%, average revenue per user down slightly.
- Adopt Me trade delay for new accounts: scam reports -5.5%, playtime +1%, revenue +2%.
- Tower Defense Simulator matchmaking (60/40 split): disconnects +40% (about 4,000 per hour out of 34,000 matches before), playtime +14%, D1 +4%. They kept the old version because of the disconnects.
- Brookhaven contextual upsell when tapping a locked item: average revenue per user +10%, payer conversion +18%, no change in playtime or retention.
- Adopt Me starter pack (cracked egg swapped for a better egg labelled "uncommon or better"): new user revenue +6%, conversion +6%, D7 +2%. Took just over a month to reach significance.
- Thumbnails: a hand drawn variant got 2x the click rate of a 3D render. Other tests gave 1.2x and 1.5x. Adopt Me runs 3 to 5 thumbnails at a time. A new minigame shot lost by 5%. Their best (a pet collection) does about 1.7x the average.

## Takeaways for us
- Our off switches already match the advice. Add A/B splits for tutorial changes.
- Thumbnails should show the core idea (cleaning a cat), not the newest update. Home page viewers are new players.
- Upsells must stay honest and tap only. Show odds. No auto popups.

## Quotes
- "a remote controlled if statement" (on feature flags)
