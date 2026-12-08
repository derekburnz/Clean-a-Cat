# Game page thumbnails: keep, cut or replace (issue 2271, 2026-12-08)

## Answer
Keep pictures 1, 2 and 5. Keep 3 only if a new player sees the helpers and several tubs in the first 3 minutes (check below). Cut 4. Use four pictures at most for Home, in this order: 1, 2, 3, 5. Less is not better below three: Roblox turns personalization on at two and says to keep a diverse set active.

## Limits of this read (be honest)
Roblox game pages, Discover and Charts load by script and the Roblox web APIs are blocked from a cloud thread (fetch returned only an empty shell or an error). So the per game table asked for in the issue (thumbnail count, order, logo, text on 10 or more cozy and pet games) is NOT done. Only Adopt Me's page shell was readable, and it showed no image list. A Sync-Agent read on the PC is needed for that table (follow-up below). The verdicts here rest on Roblox's own guidance and on looking at our five pictures; everything else is marked GUESS.

## What Roblox says (OFFICIAL, read 2026-12-08 from stored copies)
- Up to 10 images or videos on the detail page. Home personalization uses 2 to 5 active thumbnails, 16:9, ideally 1920 by 1080, under 3 MB. Source: https://create.roblox.com/docs/production/promotion/thumbnails
- Imagery should show "relevant imagery on what players should expect when they join". Do not show mechanics or UI that are not really in the game. Use text sparingly, only to describe gameplay. No essential text at the bottom (player count can cover it). Same source.
- Staff post, 2024-10-24: keep a diverse set active; thumbnails that match what players can expect are rewarded; avoid click bait that leads to quick bounces. Source: https://devforum.roblox.com/t/get-your-thumbnails-ready-for-thumbnail-personalization/3226599
- From 2026-10-19 a game needs at least one custom thumbnail to get Home impressions. Source: https://devforum.roblox.com/t/homepage-recommendation-eligibility-now-requires-a-custom-thumbnail/4945086
- DEV opinion, one case: a dev swapped 4 of 5 thumbnails and saw impressions jump 70 times while play-through fell from about 1.4% to 0.03%. No staff reply. Treat as a warning that a new set gets a fresh, noisy test, not as a rule. Source: https://devforum.roblox.com/t/home-thumbnail-impressions-jumped-70x-after-changing-thumbnails-qualified-play-through-rate-fell-to-003/4935276
- Roblox does not publish a bounce number or a best picture count. Anything beyond the lines above is a GUESS.

## Audience (young kids, cozy cat care)
GUESS, no source: little kids and their parents respond to one big friendly face, bright flat colour and an obvious action (washing, bubbles). They do not read small words, so text should be the logo only. Pictures must work from the picture alone (project rule). All five of ours follow that.

## Verdict per picture
Check column: does it appear in the first 3 minutes of our game? Derek or Sync-Agent must confirm each "confirm" in Studio on dev; I could not run Studio.

| # | Picture | Verdict | Reason | First 3 minutes? |
|---|---|---|---|---|
| 1 | Split muddy and clean cat, logo on top | Keep, first | Shows the whole promise in one glance: dirty to clean. Honest. Logo is small at phone size, so the split carries it | Yes, the muddy cat and wash are the first task |
| 2 | Logo beside gold claw foot tub with cat in foam | Keep, second | Clear subject, big logo, matches the core action | Confirm the tub style is the starter tub, not a later upgrade (rule: no late hero art) |
| 3 | Logo over three cats in tubs and three helpers | Keep only if the check passes, third | Cute and busy, but small figures read poorly at phone size (GUESS) and helpers are likely hired after the start | Confirm helpers and 3 tubs are seen early; if not, replace with the sponge picture below |
| 4 | Three pets and a crate, no logo | Cut | No action, no logo, and crates are a paid random item and a rare pet look; a new player may not meet them in 3 minutes, so it promises more than the start shows | Confirm; likely no |
| 5 | Dark cat in cardboard box, logo | Keep, last | Strong face, cozy, honest arrival moment. Dark fur on bright blue is the lowest contrast of the set, so check it at phone size | Confirm a stray in a box is what a new player meets first |

## Recommended set
Home: 1, 2, 3 (if check passes) and 5; four active, Roblox picks per player, so order here only matters for the detail page. Detail page order: 1, 2, then the action pictures already in `store-page-uploads/2-detail-page-images` (scrub the mud, helpers, counter), most real gameplay first. No new text beyond the logo.

## Replacement idea (not built here)
store-art brief, one line: Home thumbnail of the sponge scrubbing a muddy cat with bubbles and the logo, taken from the real first-minute scene (same look as detail-04), to take slot 3 if the helper check fails.

## Follow up
- Sync-Agent PC read of at least 10 Roblox game pages (cozy, pet and care games first, a few top games for comparison): thumbnail count, order, first picture, logo, text, match to the real start. Then fill a table here.
- Do not swap the whole set at once after launch (see the 70 times case); change one picture at a time, per the playbook.
