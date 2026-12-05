# Growth review of the build catalogue draft (2026-11-30 ET)

Source: Gameplay-Engineer/build-catalogue-2026-11-30.md. Checked against BuildRules.luau (code), the benchmark sheet and the current switches. Labels: SEEN = read in the code or the draft, JUDGMENT = my call, not proven.

## What checks out (SEEN)
- Every Built row matches code: Brush Table 40 / 10 s, Blow Dryer 75 / 60 s, Second Tub 60 / 15 s, Third Tub 1,000 / 30 min, Fourth Tub 5,000 / 4 h, Cat Hotel 1,500 / 20 min, Hotel Rooms 3,000 / 30 min and 8,000 / 1 h, Garden 25,000 / 24 h.
- The "cheap in seconds, mid in minutes to hours, big in 8 to 24 h" ladder is the usual idle and tycoon ladder, and the first long build (Third Tub, about 40 minutes of early income) lands inside the first session, which the onboarding funnel wants.

## Suggested changes
1. **VIP Room is missing from the list.** Code has two versions: 100 coins / 8 h without tubBuilds and 15,000 / 12 h with it. Say which is the plan and add the row.
2. **Duplicate rows disagree.** Rain Shower Head (row 11) is 900 / 20 min but tier 3 of Rinser (row 20) is "Rain Shower" at 3,000 / 30 min. Marble Counter (13) matches tier 3 of Counter (22) at 6,000 / 3 h. Merge 11 into 20 and 13 into 22 and keep one price each.
3. **Cap step speed.** Rinse 20% from the shower plus 15% a tier over four tiers, and Scrub 15% a tier, would make a hand wash close to instant, which undoes washPace (each step 4 to 5 s on purpose). JUDGMENT: total hand-step speed bonus at most 30%; give bigger gains to helpers' wash speed, tips and refill instead.
4. **Cap tip bonuses.** Counter (+8), Marble (+5), Chandelier (+3), Wallpaper (+2), Plants (+1) stack to about 19% tips. JUDGMENT: fine, but say the cap in code (for example 20%) so a later item cannot push it past.
5. **24 h builds.** Derek asked 24 h or 12 h. JUDGMENT: use 20 h, not 24: a player who comes back at the same time tomorrow finds it done, with a little room; at 24 h a few minutes early means "not ready" and a sale prompt for Finish now, which on a young audience reads as a dark pattern (rule 10). Finish now stays optional and never gates play (already in the draft).
6. **Room slot queue.** One room slot with Garden 24 h, VIP 12 h, Rooftop 24 h, Grooming 8 h, Café 6 h, Front Garden 1 h, Sign tiers 10 min / 2 h / 8 h is about four days of waiting in one slot. Either make the Sign and Front Garden "station" slot items, or add a note that Second Builder (the pass) is not needed to progress.
7. **Price curve at the top.** Garden 25,000 and Rooftop 30,000 are only 1.2 times apart while the 24 h gate dominates. At 4,000 to 8,000 coins an hour the price is 4 to 8 hours of play. JUDGMENT: Rooftop 45,000 so each big build feels a step up.
8. **Decor (rows 23 to 27)** at 150 to 7,500 coins for +1% to +3%: fine as cosmetics, but do not write "bonus" in the card words; say "looks nice" so a player never feels short for skipping it (rule 10).
9. **Funnel hook.** Keep one 8 h or longer build purchasable by minute 45 of session one (VIP Room at 100 coins / 8 h was the original idea). That is the D1 return reason; log it with long_build_started.

## Starter Pack on dev (checked)
- Code: with starterAlways on and the dev game id, StarterService shows the pack from the first second and a fresh 72 h starts when the clock ends (StarterService.luau, always()). Review-QA's log shows starterAlways turned on in dev at 8:02 PM ET on 11-28 (flags run 276) and merged in PR 1259.
- Caveats: it hides once the player owns any pack part (by design), and on small phones the ad hides when the quest tracker or jump-button clearance leaves no room (adJumpClear, questTracker). Both are on in dev. A desktop window always has room.
- I did not see the pack on a live Studio dev session myself; Sync-Agent should confirm on dev with a fresh save on desktop.
