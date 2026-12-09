# Clean a Cat store page uploads (2026-11-27)

Everything you upload to the game's page, sorted by Roblox slot. All pictures are free of fur clumps and puffs, and went (or are going) through Review-QA's image gate; the gate status is in `GATE-STATUS.txt`. Roblox sizes are from Roblox's own icon and thumbnail pages.

Where in Creator Hub: Creator Hub, the experience, Configure, Places, the start place.

## 1. Icon (folder `1-icon`)
- Slot: **Icon**. One icon per language. Roblox wants a square of at least 512 by 512; it can show as small as about 150 by 150, so look at it small.
- Upload **one** of:
  - `icon-A-with-title-512.png` (the orange cat in the tub with the CLEAN A CAT text, what you asked for), or
  - `icon-A-plain-512.png` (same picture without text).
  My pick: with the title, since you asked for it and it still reads at the small size (see `phone-size-check.png`, the two small squares).
- `spare-icon-E-512-not-for-launch.png`: your plan answer says A stays alone until launch, then A against E in an Experiments test. Keep it for then; do not upload it now.

## 2. Experience detail page images (folder `2-detail-page-images`)
- Slot: Thumbnails, **Experience Detail Page** tab. 16:9, ideally 1920 by 1080, up to 10 images, png is fine. Roblox says player count and other info can cover the bottom edge, so key text is kept off the bottom.
- Upload in this order (these show what the game is):
  1. `detail-01-half-muddy-vs-clean.png` (the side by side muddy versus clean cat)
  2. `detail-02-name-and-bath.png`
  3. `detail-03-busy-spa.png`
  4. `detail-04-scrub-the-mud.png` (the sponge on a muddy cat)
  5. `detail-05-helpers-at-work.png`
  6. `detail-06-stray-in-box.png`
  7. `detail-07-cats-waiting-at-the-counter.png` (customers and their cats at the counter window)
  8. `detail-08-pets-from-crates.png` (a crate opening with pets)

## 3. Homepage thumbnails (folder `3-homepage-thumbnails`)
- Slot: Thumbnails, **Home Page** tab (Roblox's home page personalization). Two to five active at once; each under 3 MB and 1920 by 1080. Roblox shows them to different players and keeps the best performer for each group, so turn on all four.
- Upload in this order (one big subject, little clutter, short or no text, nothing key at the bottom or top right):
  1. `home-1-half-muddy-vs-clean.png`
  2. `home-2-cat-in-foam-with-sponge.png`
  3. `home-3-title-and-cat.png`
  4. `home-4-stray-in-box.png`
- `phone-size-check.png` shows all four at about the size of a phone tile; each still reads.

## 4. Event picture (folder `4-event-picture`)
- Slot: the Roblox event's own picture (Creator Hub, the experience, Events, the event, its thumbnail). 16:9, 1920 by 1080, under 3 MB. Every event we create gets its own picture, never Roblox's default (Derek, 2026-12-08; `playbooks/store-copy-and-event-cards.md`, Event cards).
- `CleanACat_Event_Winter.png`: Winter Bells (issue 2280). The snowy town ring at night with the big lit tree, the string lights, falling snow, and in front, standing on the snow, Jingle the event pet with four pets and rare cats, the pets wearing the event shop's outfits (knit scarf, elf hat, reindeer antlers, snowflake collar, Santa hat), the four winter townsfolk behind, the event's name and our small logo. Second version (Derek, 2026-12-08: feet on the ground, a level camera, the limited time outfits and the rarer pets and cats). Made by `assets/clean-a-cat/blender/event_picture.py` from the game's own model files. `CleanACat_Event_Winter-400.png` is the small size check. Image gate: Review-QA, on the PR for issue 2280.
- Event pictures may be bolder than the store thumbnails, since the people who see them already play the game (Derek, 2026-12-08), but they still show only what the event really has: no counts, prices or "free".

## Rules kept
No fur clumps or puffs in any picture. No hands or gestures. No ambiguous shapes in the top right corner. Files are named in upload order so you can drag them in one after the other.
